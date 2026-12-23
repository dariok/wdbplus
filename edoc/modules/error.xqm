xquery version "3.1";

module namespace wdbErr = "https://github.com/dariok/wdbplus/errors";

import module namespace config = "https://github.com/dariok/wdbplus/config" at "wdb-config.xqm";
import module namespace functx = "http://www.functx.com";

declare namespace response = "http://exist-db.org/xquery/response";
declare namespace map      = "http://www.w3.org/2005/xpath-functions/map";

declare function wdbErr:getError ( $node as node(), $map as map(*) ) as element() {
  element { local-name($node) } {
    $node/@class,
      try {
        parse-xml(request:get-attribute("org.exist.forward.error"))/*
      } catch * {
        request:get-attribute("org.exist.forward.error")
      }
  }
};

declare function wdbErr:error ( $data as map (*) ) as element()+ {
  (: This map will contain the error variables created when catching an error;
     most importantly, $data?value = $err:value should include what is handed
     over by the third argument of fn:error#3 :)

  let $error := switch ( xs:string($data("code")) )
    case "wdbErr:wdb0000"
    case "wdb0000"
      return "No file could be found for the ID supplied in the request: " || $data("err:value")?id
    case "wdbErr:wdb0001"
    case "wdb0001" return "Multiple files were found for the ID supplied. Unable to determine which one to display."
    case "wdbErr:wdb0002"
    case "wdb0002" return "No transformation was found to display the file."
    case "wdbErr:wdb0003"
    case "wdb0003" return "No metadata file could be found for the project."
    case "wdbErr:wdb0004"
    case "wdb0004" return "The requested file is not readable by the current user."
    case "wdbErr:wdb0200"
    case "wdb0200" return "Project not found."
    case "wdbErr:wdb0201" return "Error evaluating steps for view"
    case "wdbErr:wdb0404"
      return "file not found for path " || $data("err:value")?pathToFile
    case "wdbErr:wdb1001"
    case "wdb1001" return "An error occurred while applying the transformation."
    case "wdbErr:wdb1002" return "Error applying XQuery for transformation."
    case "wdbErr:wdb2001" return "Module not found."
    case "wdbErr:wdb2002" return "Error executing wdbq:query($map as map(*))"
    case "wdbErr:wdb2101" return "Module not found for addin."
    case "wdbErr:wdb2102" return "Error executing wdbadd:main($map as map(*))"
    case "wdbErr:wdb3001" return "Error creating model in function.xqm"
    default return "An unknown error has occurred: " || $data("code")

  let $statusCode := if ( $data?value instance of map(*) and exists($data?value?responseCode) )
    then $data?value?responseCode
    else if ( xs:string($data?code) = ("wdbErr:wdb0200", "wdbErr:wdb0000", "wdb0000", "wdbErr:wdb0404") )
    then 404
    else 418

  let $errorMap := map:merge(($data, map:entry("user", sm:id())))
    , $prettyPrint := wdbErr:get($errorMap, '')
  
  let $errorContent := if ( $statusCode = 404 )
    then (
      <h2>Seite nicht gefunden</h2>,
      <p>Leider konnten wir die angegebene Seite nicht finden. <a href=".">nach oben</a></p>
    )
    else (
      <h2>Something has gone wrong...</h2>,
      <p>{ $error }</p>,
      <p>ID: { wdbErr:store("error", $error, $errorMap) }</p>,
      <details>
        <summary>Logged error details:</summary>
        { $prettyPrint }
      </details>
    )

  return (
    util:log("error", $error),
    util:log("info", $data),
    if ( response:exists() ) then response:set-status-code($statusCode) else (),
    <div class="error">{ $errorContent }</div>
  )
};

declare function wdbErr:get ( $test as item()*, $prefix as xs:string* ) as element(dl) {
  <dl>{
    typeswitch ($test)
      case array(*) return
        for $n in (1 to array:size($test)) return
          wdbErr:get($test($n), $prefix || ' → [' || $n || ']')
      case map(*) return
        for $key in map:keys($test) return
        try {  
          if ($test($key) instance of map(*))
            then wdbErr:get($test($key), string-join(($prefix, $key), ' → '))
          else if ($test($key) instance of function(*))
            then (<dt>{string-join(($prefix, $key), ' → ')}</dt>, <dd>{function-name($test($key))}#{function-arity($test($key))}</dd>)
          else if ($test($key) instance of xs:string 
                  or $test($key) instance of xs:boolean 
                  or $test($key) instance of xs:integer 
                  or $test($key) instance of xs:double)
          then wdbErr:get($test($key), string-join(($prefix, $key), ' → '))
          else (<dt>{string-join(($prefix, $key), ' → ')}</dt>, <dd>{functx:atomic-type($test($key))}</dd>)
        } catch * {
          functx:atomic-type($key) || " - " || functx:atomic-type($prefix)
        }
      case element(*) return
        (<dt>{string-join(($prefix, "element(" || local-name($test) || ")"), ' → ')}</dt>, <dd>{normalize-space($test)}</dd>)
      default return (<dt>{$prefix}</dt>, <dd>{$test}</dd>)
  }</dl>
};

declare function wdbErr:store ( $type as xs:string, $description as xs:string, $content as map(*) ) as xs:string {
  let $id := util:uuid()

  return (
    $id,
    update insert 
        <error xmlns="https://github.com/dariok/wdbplus/errors" xml:id="e-{$id}">
          <desc>{ $description }</desc>
          <type>{ $type }</type>
          <date>{ xs:dateTime(current-dateTime()) }</date>
          <content>{ wdbErr:get($content, '') }</content>
        </error>
      into doc($config:edocBaseDB || "/logs/errors.xml")//wdbErr:errors
  )
};
