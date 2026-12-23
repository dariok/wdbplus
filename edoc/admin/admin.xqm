xquery version "3.1";

module namespace wdbAdmin = "https://github.com/dariok/wdbplus/Admin";

import module namespace config = "https://github.com/dariok/wdbplus/config" at "../modules/wdb-config.xqm";
import module namespace wdbErr = "https://github.com/dariok/wdbplus/errors" at "../modules/error.xqm";
import module namespace wdbm   = "https://github.com/dariok/wdbplus/model"  at "../modules/model.xqm";

declare namespace meta      = "https://github.com/dariok/wdbplus/wdbmeta";
declare namespace sm        = "http://exist-db.org/xquery/securitymanager";
declare namespace templates = "http://exist-db.org/xquery/html-templating";
declare namespace wdb       = "https://github.com/dariok/wdbplus/wdb";

(:~
 : populate the model for admin pages
 : 
 : @param $ed The ID of a _project_
 : @return    The model
 :)
declare
    %templates:default("ed", "data")
function wdbAdmin:start ( $node as node(), $model as map(*), $ed as xs:string ) as item()* {
  try {
    map:merge((
      wdbm:populateModel((), $ed, "", "", ""),
      map:entry("page", substring-after(request:get-uri(), "admin/"))
    ))
  } catch * {
    error(
      $err:code,
      $err:description || '<br/><a href="?">back</a><br/>',
      map { "value": $err:value, "additional": $err:additional, "description": $err:description }
    )
  }
};

declare function wdbAdmin:getEd ( $node as node(), $model as map(*) ) as item()+ {(
  comment { "Created in admin.xqm for "|| $node/@data-template },
  <meta name="ed" content="{ $model?ed }" />,
  <meta name="path" content="{ $model?pathToEd }" />
)};

declare function wdbAdmin:heading ( $node as node(), $model as map(*) ) as element()+ {
  let $opts := if (request:get-parameter('job', '') != '')
    then <span class="dispOpts"><a href="global.html">globale Optionen</a></span>
    else ()
    
  return (
    <h1>{
      comment { "Created in admin.xqm for "|| $node/@data-template },
      if ($model?page = 'admin.html') then
        "Admin-Seite"
      else if ($model?page = 'global.html') then
        "Globale Einstellungen"
      else if ($model?ed = '') then
        "Projekte"
      else (
        "Projekt ",
        <i>{$model?title}</i>,
        " (" || $model?ed || ")"
      )
    }</h1>,
    $opts
  )
};

declare function wdbAdmin:getAside ( $node as node(), $model as map(*) ) as element() {
  <aside>
    { $node/@id }
    { comment { "Created in admin.xqm for "|| $node/@data-template } }
    <div>
      <h3>Funktionen</h3>
      {
        switch ( $model?page )
          case "projects.html" return (
            <a href="new.html?ed={$model?ed}">(Unter-)Projekt erstellen</a>,<br/>,
            <a href="directoryForm.html?ed={$model?ed}">Dateien hochladen</a>
          )
          default return ()
      }
    </div>
    <hr/>
    <div>
      <h3>Übergeordnetes Projekt</h3>
      {
        let $parent := try { doc($model?filePathInfo?parentProject || '/wdbmeta.xml') } catch * { () }
        return if ( not(empty($parent)) )
          then <a href="projects.html?ed={ $parent/meta:projectMD/@xml:id }">{ string($parent//meta:title[@type='main']) }</a>
          else <span>kein übergeordnetes Projekt verlinkt</span>
      }
    </div>
    <hr/>
    <div>
      <h3>Unterprojekte</h3>
      <ol>
        {
          for $subproject in doc($model?infoFileLoc)//meta:struct[@file]
            return <li><a href="projects.html?ed={ $subproject/@file }">{ string($subproject/@label) }</a></li>
        }
      </ol>
    </div>
    <hr/>
    <div>
      <h3>Projekt-Info</h3>
      <details>
        <summary>$model</summary>
        <dl>{ wdbErr:get($model, "") }</dl>
      </details>
    </div>
  </aside>
};

declare function wdbAdmin:css ( $node as node(), $model as map(*) ) as item()* {
  comment { "Created in admin.xqm for "|| $node/@data-template },
  if ( unparsed-text-available($config:data || "/resources/css/wdb.css") )
    then <link rel="stylesheet" type="text/css" href="$global/css/wdb.css" />
    else (),
  if ( unparsed-text-available($config:data || "/resources/css/admin.css") )
    then <link rel="stylesheet" type="text/css" href="$global/css/admin.css" />
    else ()
};
