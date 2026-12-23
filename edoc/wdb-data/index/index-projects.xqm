xquery version "3.1";

module namespace index = "https://github.com/dariok/wdbplus/index";

import module namespace config = "https://github.com/dariok/wdbplus/config" at "/db/apps/edoc/modules/wdb-config.xqm";

declare namespace meta  = "https://github.com/dariok/wdbplus/wdbmeta";

declare function index:index() as item()+ {
  let $projects := (collection("/db/wdb-data/editions")//meta:projectMD, doc("/db/apps/edoc/documentation/wdbmeta.xml")//meta:projectMD
  return (
    util:log("info", "starting to recreate project and file index"),
    update delete doc($config:dataBase || "index/project-index.xml")/index:index/*,
    update delete doc($config:dataBase || "index/file-index.xml")/index:index/*,

    for $project in collection($config:data)//meta:projectMD
      let $path := util:collection-name($project)
      let $files := $project//meta:file
      let $file-entries := for $file in $files
        return <file xmlns="https://github.com/dariok/wdbplus/index"
            xml:id="{ $file/@xml:id }"
            project="{ base-uri($file) }"
        />
      
      return (
        update insert <project xmlns="https://github.com/dariok/wdbplus/index"
            xml:id="{ $project/@xml:id }"
            path="{ $path }"
            title="{ $project/meta:titleData/meta:title[1] }"
          >{
            if ( $projects//meta:ptr[@xml:id = $project/@xml:id] )
            then attribute parent { $projects//meta:ptr[@xml:id=$project/@xml:id]/ancestor::meta:projectMD/@xml:id }
            else ()
          }</project> into doc($config:dataBase || "index/project-index.xml")/index:index,
        if ( not(empty($file-entries)) )
          then update insert $file-entries into doc($config:dataBase || "index/file-index.xml")/index:index
          else ()
      ),
    xmldb:reindex($config:dataBase || "index")
  )
};
