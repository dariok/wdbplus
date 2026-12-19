(:~
 : WDB-FILES.XQM
 : 
 : basic functions dealling with the availability and permissions of resources
 : 
 : functio creata PRID KAL APR MMXX
 : 
 : Vienna, Dario Kampkaspar – dario.kampkaspar(at)ulb.tu-darmstadt.de
 :)

xquery version "3.1";

module namespace wdbFiles = "https://github.com/dariok/wdbplus/files";

import module namespace config = "https://github.com/dariok/wdbplus/config" at "wdb-config.xqm";
import module namespace functx = "http://www.functx.com"                    at "/db/system/repo/functx-1.0.1/functx/functx.xq";

declare namespace meta    = "https://github.com/dariok/wdbplus/wdbmeta";
declare namespace request = "http://exist-db.org/xquery/request";
declare namespace util    = "http://exist-db.org/xquery/util";
declare namespace wdbErr  = "https://github.com/dariok/wdbplus/errors";

(:~
 : Return the path to all Resources with a given ID
 :
 : This function looks within a project’s metadata file, i.e. wdbmeta.xml, and returns all paths found. If a file has no
 : xml:id or has an xml:id but is not “registered” with its project’s metadata, it wont’t be returned. Also, this
 : function will return all files with a given ID; it is up to the caller to act upon this accordingly.
 :
 : @param $collection as xs:string: path the collection in which to search
 : @param $id as xs:string: the ID value to be used
 : @return attribute()* the path attributes to the files as stored in the meta data files
 :)
 declare function wdbFiles:getFilePaths ( $collection as xs:string, $id as xs:string ) as attribute()* {
  let $candidates := collection($collection)//id($id)

  return (
    $candidates[self::meta:file]/@path,
    $candidates[self::meta:struct]/@xml:id
  )
};

(:~
 : Return the absolute Path to the file identified by the path attribute
 : 
 : @param $path as attribute() an attribute node from wdbmeta
 : @return xs:anyURI
 :)
declare function wdbFiles:getAbsolutePath ( $path as attribute() ) as xs:anyURI {
  let $base := functx:substring-before-last(base-uri($path), '/')
    , $val := string($path)
  
  return if ( starts-with($val, $base) )
    then xs:anyURI($val)
    else xs:anyURI($base || '/' || $val)
};

(:~
 : return a map with the path to a file split into its parent collection (which may be different from the
 : project collection) and its file name
 :
 : @param $id as xs:string: the ID of the file (which should be unique)
 : @return map(string, string) with keys including "type", "projectPath", "collectionPath", and "fileName"
 : @throws wdbErr:wdb0000
 : @throws wdbErr:wdb0001
 : @throws wdbErr:wdb1001
:)
declare function wdbFiles:getFullPath ( $id as xs:string ) as map( xs:string, xs:string )? {
  let $file-hint := doc("/db/apps/edoc/index/file-index.xml")/id($id)
    , $project-hint := doc("/db/apps/edoc/index/project-index.xml")/id($id)
    , $file := if ( count($project-hint) )
        then doc($project-hint[1]/@path || "/wdbmeta.xml")/id($id)
        else if ( count($file-hint) )
        then doc($file-hint[1]/@project)/id($id)
        else error(
            xs:QName('wdbErr:wdb0000'),
            "no file with ID " || $id,
            map { "id": $id }
          )
    , $request := if ( request:exists() ) then request:get-url() else 'no request context'

  return
    if ( count($file) = 0 ) then
      error(
        xs:QName('wdbErr:wdb0000'),
        "no file with ID " || $id,
        map { "id": $id, "request": $request }
      )
    else if ( count($file-hint) gt 1 ) then
      error(
        xs:QName('wdbErr:wdb0001'),
        "multiple files with ID " || $id,
        map { "id": $id, "request": $request }
      )
    else if ( count($project-hint) gt 1 ) then
      error(
        xs:QName('wdbErr:wdb1001'),
        "multiple projects with ID " || $id,
        map { "id": $id, "request": $request }
      )
    else if ( $file[self::meta:projectMD or self::meta:struct] ) then
      let $projectPath := base-uri($file) => substring-before("wdbmeta.xml")
      return map {
        "collectionPath": xs:anyURI($projectPath),
              "fileName": xs:anyURI("wdbmeta.xml"),
           "mainProject": wdbFiles:findMainProject($projectPath),
         "parentProject": wdbFiles:findParentProject($projectPath, $id),
           "projectPath": xs:anyURI($projectPath),
                  "type": "project"
      }
    else if ( starts-with($file/@path, '$') ) then
      let $projectPath := base-uri($file) => substring-before("wdbmeta.xml")
        , $peer := $file => substring(2) => substring-before('/')
        , $id := $file => substring-after('/')
      return map {
        "type": "peer",
        "projectPath": $projectPath,
        "fileURL": doc("../config.xml")/id($peer) || '/' || $id
      }
    else
      let $projectPath := base-uri($file[self::meta:file]) => substring-before("wdbmeta.xml")
        , $path := $projectPath || $file[self::meta:file]/@path

      return map {
        "collectionPath": xs:anyURI(functx:substring-before-last($path, '/')),
              "fileName": xs:anyURI(functx:substring-after-last($path, '/')),
              "fullPath": xs:anyURI($path),
           "mainProject": xs:anyURI(wdbFiles:findMainProject($projectPath)),
           "projectPath": xs:anyURI($projectPath),
                  "type": "file"
      }
};

(:~
 : Find the parent project: if a wdbmeta.xml imports the current project, use it; else, ascend and look for an import
 : there. Use if present. Ulitmately, if even $wdb:data/wdbmeta.xml does not exist, panic.
 :
 : @param $projectPath a string representation of the path to the project
 : @returns the path to the main project
 :)
declare function wdbFiles:findParentProject ( $projectPath as xs:string, $id as xs:string ) as xs:anyURI {
  if ( doc-available($projectPath || "/wdbmeta.xml")
       and doc($projectPath || "/wdbmeta.xml")//meta:ptr[@xml:id = $id]
  ) then
    xs:anyURI($projectPath)
  else if ( substring-after($projectPath, $config:data) = '' ) then
    xs:anyURI($config:data)
  else
    wdbFiles:findParentProject(functx:substring-before-last($projectPath, '/'), $id)
};

(:~
 : Find the main project: if a project.xqm is present in $projectPath, use it; else, ascend and look for project.xqm
 : there. Use if present. Ulitmately, if even $config:data/project.xqm does not exist, panic.
 :
 : @param $projectPath a string representation of the path to the project
 : @returns the path to the main project
 :)
declare function wdbFiles:findMainProject ( $projectPath as xs:string ) as xs:anyURI {
  if ( util:binary-doc-available($projectPath || "/project.xqm") ) then
    xs:anyURI($projectPath)
  else if ( substring-after($projectPath, $config:data) = '' ) then
    xs:anyURI($config:data)
  else
    wdbFiles:findMainProject(functx:substring-before-last($projectPath, '/'))
};

(:~
 : Check whether the current user has the right to access the file with the given mode
 : 
 : @param $collection: the collection in which to search for the ID
 : @param $id as xs:string: the ID value to be used
 : @param $mode as xs:string: the access mode
 : @return false() if access is not possible, xs:anyURI (full path) otherwise
 :)
declare function wdbFiles:hasAccess ( $collection as xs:string, $id as xs:string, $mode as xs:string ) {
  let $file := wdbFiles:getFilePaths($collection, $id)

  return if (count($file) = 0)
  then error(xs:QName("wdbErr:wdb0000"))
  else if (count($file) = 1)
  then
    let $path := wdbFiles:getAbsolutePath($file[1])
    return if (sm:has-access($path, $mode)) then $path else false()
  else error(xs:QName("wdbErr:wdb0001"))
};

(:~
 : Return the modification date adjusted to GMT, without milliseconds
 :
 : @param $collectionPath xs:string path to the base collection
 : @param $id xs:string ID of the file
 : @return xs:dateTime
 :)
declare function wdbFiles:getModificationDate ( $id as xs:string ) as xs:dateTime {
  let $path := wdbFiles:getFullPath($id)
  
  return wdbFiles:getModificationDate($path?collectionPath, $path?fileName)
};

(:~
 : Return the modification date adjusted to GMT, without milliseconds
 :
 : @param $collectionPath xs:string path to the base collection
 : @param $fileName xs:string the name of the file
 : @return xs:dateTime
 :)
declare function wdbFiles:getModificationDate ( $collectionPath as xs:string, $fileName as xs:string ) as xs:dateTime {
  let $dateTime := xmldb:last-modified($collectionPath, $fileName)
    , $adjusted := adjust-dateTime-to-timezone($dateTime, xs:dayTimeDuration("-PT0H0M"))
    
  return xs:dateTime(format-dateTime($adjusted, "[Y]-[M01]-[D01]T[H01]:[m]:[s]Z"))
};

declare function wdbFiles:evaluateIfModifiedSince ( $id as xs:string, $requestedModified as xs:string+ ) as xs:double {
  let $path := wdbFiles:getFullPath($id)

  return wdbFiles:evaluateIfModifiedSince($path?collectionPath, $path?fileName, $requestedModified)
};

(:~
 : evaluate If-Modified-Since and return either 200 or 304
 :)
declare function wdbFiles:evaluateIfModifiedSince ( $collectionPath as xs:string, $fileName as xs:string, $requestedModified as xs:string+ ) as xs:double {
  let $modifiedWithoutMillisecs := wdbFiles:getModificationDate($collectionPath, $fileName)
    , $requestedModifiedParsed :=
        if ( $requestedModified castable as xs:dateTime )
          then $requestedModified
          else parse-ietf-date(string-join($requestedModified))
  
  return if ( $requestedModifiedParsed lt $modifiedWithoutMillisecs )
    then 200
    else 304
};

(:~
 : format a given datetime as IETF date
 :
 : @param gmtDateTime an xs:dataTime adjusted to GMT
 : @returns xs:string formated as an IETF date
 :)
declare function wdbFiles:ietfDate ( $gmtDateTime as xs:dateTime ) as xs:string {
  format-dateTime($gmtDateTime, "[FNn,3-3], [D00] [MNn,3-3] [Y] [H01]:[m]:[s] GMT")
};
