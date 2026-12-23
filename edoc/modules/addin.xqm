(: Main entry point to work with addins.
 : DK Dario Kampkaspar
 : created 2020-10-07 DK :)
xquery version "3.1";

module namespace wdbAddinMain = "https://github.com/dariok/wdbplus/addins-main";

import module namespace config = "https://github.com/dariok/wdbplus/config" at "wdb-config.xqm";
import module namespace wdb    = "https://github.com/dariok/wdbplus/wdb"    at "app.xqm";

declare namespace request = "http://exist-db.org/xquery/request";
declare namespace wdbadd  = "https://github.com/dariok/wdbplus/addins";
declare namespace wdbErr  = "https://github.com/dariok/wdbplus/errors";
declare namespace wdbfp   = "https://github.com/dariok/wdbplus/functionpages";

(: load the main XQuery module for the requested addin. It is mandatory these implement wdbadd:main($map as map(*)) :)
declare function wdbAddinMain:body ( $node as node(), $model as map(*) ) as element()+ {
  let $addinName := substring-before(substring-after(request:get-uri(), 'addins/'), '/')
    , $path := "/db/apps/edoc/addins/" || $addinName || "/addin.xqm"
    , $map := map { "location-hints": $path }
  
  let $module := try {
    load-xquery-module("https://github.com/dariok/wdbplus/addins", $map)
  } catch * {
    error(xs:QName('wdbErr:wdb2101'), $err:description, map {
        "path": $path,
        "model": $model,
        "location": $err:module || '@' || $err:line-number || ':' || $err:column-number
      }
    )
  }
  
  return try {
    let $function := $module?functions?(xs:QName("wdbadd:main"))?1
    return $function($model)
  } catch * {
    error(xs:QName('wdbErr:wdb2102'), $err:description, map {
        "path": $path,
        "model": $model,
        "err": $err:value,
        "module": $module,
        "available": system:function-available(xs:QName("wdbadd:main"), 1),
        "functions": inspect:module-functions(xs:anyURI($path)),
        "location": $err:module || '@' || $err:line-number || ':' || $err:column-number
      }
    )
  }
};

declare function wdbAddinMain:getHead ( $node as node(), $model as map(*) ) as element(head) {
  <head>
    <!-- created by wdbAddinMain:getHead -->
    <meta http-equiv="Content-Type" content="text/html; charset=utf-8"/>
    <meta name="viewport" content="width=device-width, initial-scale=1" />
    { $config:restMetaElement }
    <title>{$model("title")}</title>
    <link rel="stylesheet" type="text/css" href="$shared/css/wdb.css"/>
    {
      if ( util:binary-doc-available($config:data || "/resources/css/wdb.css") )
        then <link rel="stylesheet" type="text/css" href="$global/css/wdb.css" />
        else ()
    }
    <link rel="stylesheet" type="text/css" href="$shared/css/function.css" />
    {
      if ( util:binary-doc-available($config:data || "/resources/css/function.css") )
        then <link rel="stylesheet" type="text/css" href="$global/css/function.css" />
        else ()
    }
    <link rel="stylesheet" type="text/css" href="resources/css/{ $wdbfp:resourceName }.css" />
    { wdb:getBlob($node, $model, 'jquery') }
    <script src="./$shared/js/js.cookie.js"/>
    <script src="./$shared/js/legal.js"/>
    <script src="./$shared/js/function.js"/>
    <script src="resources/js/{ $wdbfp:resourceName }.js" />
  </head>
};
