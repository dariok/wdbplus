xquery version "3.1";

(: path to the directory containing the unpacked .xar package :)
declare variable $dir external;

let $configCollection := '/db/system/config/db'

return (
  xmldb:create-collection($configCollection, "edoc"),
  (: xmldb:create-collection($configCollection || "/edoc", "addins"),
  xmldb:create-collection($configCollection || "/edoc", "rest"), :)
  xmldb:create-collection($configCollection, "wdb-data"),
  
  xmldb:store-files-from-pattern($configCollection, $dir||"/config", "**/collection.xconf", "application/xml", true())
)
