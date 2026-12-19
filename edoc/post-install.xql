xquery version "3.1";

(: path to the directory containing the unpacked .xar package :)
declare variable $dir external;

(: Note: default values set automatically during installation
   - default user and group:  wdbadmin:wdbadmins – set in repo.xml
   - default mode:            r--r--r--          – set in repo.xml
   - execute flag for XQuery: r-xr-xr-x          – set automatically https://exist-db.org/exist/apps/doc/repo.xml#sect-repoxml
 :)

let $targetCollection := '/db/apps/edoc'

(: All core elements are read-only, set in repo.xml
   We make those writable to the wdbadmin user and wdbadmins group that must be writable
 :)
return (
  (: create wdb and wdbusers if they do not exist already :)
  if ( sm:find-groups-by-groupname("wdbusers") )
    then ()
    else sm:create-group("wdbusers", "wdbadmin", "general user group"),
  if ( count(sm:find-users-by-username("wdb")) )
    then ()
    else sm:create-account("wdb", "wdb", "wdbusers"),

  (: /data/ must be writable for admins so that projects can be created :)
  sm:chmod(xs:anyURI($targetCollection || '/data'), 'rwxrwxr-x'),
  sm:chmod(xs:anyURI($targetCollection || '/data/resources'), 'rwxrwxr-x'),
  for $global in xmldb:get-child-collections($targetCollection || '/data/resources')
    return sm:chmod(xs:anyURI($targetCollection || '/data/resources/'||$global), 'rwxrwxr-x'),
  for $r in xmldb:get-child-resources($targetCollection || '/data/resources/xsl')
    return sm:chmod(xs:anyURI($targetCollection || '/data/resources/xsl/'||$r), 'rw-rw-r--'),
  for $r in xmldb:get-child-resources($targetCollection || '/data/resources/css')
    return sm:chmod(xs:anyURI($targetCollection || '/data/resources/css/'||$r), 'rw-rw-r--'),
  sm:chmod(xs:anyURI($targetCollection || '/data/instance.xqm'), 'rw-rw-r--'),
  sm:chmod(xs:anyURI($targetCollection || '/data/wdbmeta.xml'), 'rw-rw-r--'),

  (: /addins/ must be writable for admins so that addins can be installed or created :)
  sm:chmod(xs:anyURI($targetCollection || '/addins'), 'rwxrwxr-x'),

  (: /index/ must be writable for admins so that the ID index files can be updated for projects and resources :)
  sm:chmod(xs:anyURI($targetCollection || '/index'), 'rwxrwxr-x'),
  sm:chmod(xs:anyURI($targetCollection || '/index/file-index.xml'), 'rw-rw-r--'),
  sm:chmod(xs:anyURI($targetCollection || '/index/project-index.xml'), 'rw-rw-r--'),
  sm:chmod(xs:anyURI($targetCollection || '/index/index-projects.xq'), 'r-xr-x---'),

  (: The log must be writable for everyone but readable only for admins :)
  sm:chmod(xs:anyURI($targetCollection || '/logs/errors.xml'), 'rw-rw-rw-'),

  (: TODO remove for release :)
  (: for development purposes, the routing JSON must be writable :)
  sm:chmod(xs:anyURI($targetCollection || '/rest2/v2.json'), 'rw-rw-r--'),

  if ( doc-available("/db/apps/edoc/data/instance-functions.xml") or doc-available("/db/apps/edoc/data/wdbmeta.xml") ) then
    (: previous data exist, do not change any files that may have been altered :)
    util:log("info", "wdb+ installation: skipping installation of initial files as the already exist")
  else (
    xmldb:store-files-from-pattern("/db/apps/edoc", $dir||"/init", "**/*")
    (: creation of *-functions.xml should not be necessary: xqm are either already present or moved into place after
       the trigger has been configured :)
  )
)
