xquery version "3.1";

import module namespace dbutil="http://exist-db.org/xquery/dbutil" at "/db/apps/eXide/modules/dbutils.xqm";
import module namespace index="https://github.com/dariok/wdbplus/index" at "/db/apps/edoc/wdb-data/index/index-projects.xqm";

(: Note: default values set automatically during installation
   - default user and group:  wdbadmin:wdbadmins – set in repo.xml
   - default mode:            r--r--r--          – set in repo.xml
   - execute flag for XQuery: r-xr-xr-x          – set automatically https://exist-db.org/exist/apps/doc/repo.xml#sect-repoxml
 :)

let $targetCollection := '/db/apps/edoc/'
  , $dataCollection   := '/db/wdb-data/'

(: All core elements are read-only, set in repo.xml
   We make those writable to the wdbadmin user and wdbadmins group that must be writable
 :)
return (
  (: create wdb and wdbusers if they do not exist already :)
  if ( sm:find-groups-by-groupname("wdbusers") )
    then ()
    else sm:create-group("wdbusers", "wdbadmin", "general user group"),
  if ( sm:find-users-by-username("wdb") = "wdb" )
    then ()
    else sm:create-account("wdb", "wdb", "wdbusers"),

  (: /addins/ must be writable for admins so that addins can be installed or created :)
  sm:chmod(xs:anyURI($targetCollection || '/addins'), 'rwxrwxr-x'),

  (: The log must be writable for everyone; sadly, rw--w--w- does not work :)
  sm:chmod(xs:anyURI($targetCollection || '/logs/errors.xml'), 'rw-rw-rw-'),

  (: remove the "config" collection as it is already installed into the system config and to avoid confusion :)
  xmldb:remove("/db/apps/edoc/config"),
  
  if ( xmldb:collection-available($dataCollection) )
  then
    (: previous data exist, do not change any files that may have been altered :)
    util:log("info", "wdb+ installation: skipping creation of /db/wdb-data/ as it’s already in place")
  else (
    xmldb:move("/db/apps/edoc/wdb-data/", "/db/"),

    (: /data/ must be writable for admins so that projects can be created :)
    sm:chmod(xs:anyURI($dataCollection), 'rwxrwxr-x'),
    sm:chmod(xs:anyURI($dataCollection || 'editions/resources/'), 'rwxrwxr-x'),
    for $global in xmldb:get-child-collections($dataCollection || 'editions/resources')
      return sm:chmod(xs:anyURI($dataCollection || 'editions/resources/'||$global), 'rwxrwxr-x'),
    for $r in xmldb:get-child-resources($dataCollection || 'editions/resources/xsl')
      return sm:chmod(xs:anyURI($dataCollection || 'editions/resources/xsl/'||$r), 'rw-rw-r--'),
    for $r in xmldb:get-child-resources($dataCollection || 'editions/resources/css')
      return sm:chmod(xs:anyURI($dataCollection || 'editions/resources/css/'||$r), 'rw-rw-r--'),
    sm:chmod(xs:anyURI($dataCollection || 'editions/instance.xqm'), 'rw-rw-r--'),
    sm:chmod(xs:anyURI($dataCollection || 'editions/wdbmeta.xml'), 'rw-rw-r--'),

    (: /index/ must be writable for admins so that the ID index files can be updated for projects and resources :)
    sm:chmod(xs:anyURI($dataCollection || 'index/'), 'rwxrwxr-x'),
    sm:chmod(xs:anyURI($dataCollection || 'index/file-index.xml'), 'rw-rw-r--'),
    sm:chmod(xs:anyURI($dataCollection || 'index/project-index.xml'), 'rw-rw-r--'),
    sm:chmod(xs:anyURI($dataCollection || 'index/index-projects.xq'), 'r-xr-x---'),

    (: as the update trigger will not fire, we need to create the function.xml file for instance.xqm and any project.xqm
       that comes with the package (e.g., pre-installed plugins or similar cases in individual builds) :)
    for $uri in ('/db/wdb-data/editions/instance.xqm', dbutil:find-by-mimetype(xs:anyURI("/db/wdb-data/"), "application/xquery")[ends-with(., 'project.xqm')]) return
      let $projectPath := if ( ends-with($uri, 'instance.xqm') )
          then "/db/wdb-data/editions"
          else substring-before($uri, '/project.xqm')
        , $statFileName := if ( ends-with($uri, 'instance.xqm') )
          then 'instance-functions.xml'
          else 'project-functions.xml'
    
      return xmldb:store($projectPath, $statFileName, inspect:inspect-module(xs:anyURI($uri))),

    (: apply the index configuration put in place in pre-install, hoping the triggers will be available :)
    xmldb:reindex("/db/apps/edoc"),
    xmldb:reindex("/db/wdb-data/editions"),

    (: create the initial project and file indexes :)
    index:index()
  )
)
