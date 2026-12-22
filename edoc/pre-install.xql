xquery version "3.1";

(: path to the directory containing the unpacked .xar package :)
declare variable $dir external;

declare function local:change ( $collection as xs:string ) as item()* {
  let $fullPath := "/db/system/config/db/" || substring-after($collection, '/config/')
  return (
    for $child in xmldb:get-child-resources($collection)
      return xmldb:store($fullPath, 'collection.xconf', doc($collection||$child)),
    for $cat in xmldb:get-child-collections($collection) 
    
      return (
        xmldb:create-collection($fullPath, $cat),
        local:change($collection || $cat || '/')
    )
  )
};

let $configCollection := '/db/system/config/db'

return (
  xmldb:create-collection("/db", "temp"),
  xmldb:create-collection("/db/temp", "config"),
  xmldb:store-files-from-pattern("/db/temp/config", $dir||"/config", "**/collection.xconf", "application/xml", true()),
  local:change("/db/temp/config/"),
  xmldb:remove("/db/temp")
)
