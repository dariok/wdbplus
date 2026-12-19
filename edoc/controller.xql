(: wdb+ controller
 : based on the generic eXist-DB controller
 :
 : author: Dario Kampkaspar <dario.kampkaspar@tu-darmstadt.de>
 :)
xquery version "3.1";

import module namespace request = "http://exist-db.org/xquery/request"      at "java:org.exist.xquery.functions.request.RequestModule";
import module namespace config = "https://github.com/dariok/wdbplus/config" at 'modules/wdb-config.xqm';

declare namespace exist  = "http://exist.sourceforge.net/NS/exist";
declare namespace meta   = "https://github.com/dariok/wdbplus/wdbmeta";

declare variable $exist:path external;
declare variable $exist:resource external;
declare variable $exist:controller external;
declare variable $exist:prefix external;

declare variable $local:isget := request:get-method() = ("GET","get");

util:log("info", "Request-Path: " || $exist:path || "; Resource: " || $exist:resource || "; Controller: " || $exist:controller || "; Prefix: " || $exist:prefix),
(: util:log("info", request:get-method() || " " || request:get-url() || ' ? ' || request:get-query-string() || " → resource: " || $exist:resource), :)

(: static HTML page for API documentation should be served directly to make sure it is always accessible :)
if ( $local:isget and $exist:resource = ('v2.json', 'v2.html', 'v2.yaml') ) then
  <dispatch xmlns="http://exist.sourceforge.net/NS/exist">
    <forward url="{$exist:controller}/rest2/{$exist:resource}"/>
  </dispatch>
else if ( $local:isget and starts-with($exist:path, '/api/v2/swagger-ui/') ) then
  <dispatch xmlns="http://exist.sourceforge.net/NS/exist">
    <forward url="{$exist:controller}/rest2/{substring-after($exist:path, 'v2/')}"/>
  </dispatch>

(: login :)
else if ( $exist:resource = 'login' ) then
  <dispatch xmlns="http://exist.sourceforge.net/NS/exist">
    <forward url="{$exist:controller}/rest2/api.xq">
      { 
        if ( $config:configFile//config:origin = request:get-header('origin') )
        then (
          <set-header name="Access-Control-Allow-Origin" value="{ request:get-header('origin') }" />,
          <set-header name="Access-Control-Allow-Headers" value="Authorization, Content-Type" />
        )
        else ()
      }
    </forward>
  </dispatch>
(: logout :)
else if ( $exist:resource = 'logout' ) then
  <dispatch xmlns="http://exist.sourceforge.net/NS/exist">
    <forward url="{$exist:controller}/rest2/api.xq">
      { 
        if ( $config:configFile//config:origin = request:get-header('origin') )
        then <set-header name="Access-Control-Allow-Origin" value="{ request:get-header('origin') }" />
        else ()
      }
    </forward>
  </dispatch>

(: REST API :)
else if ( contains($exist:path, 'api/v2') ) then
  <dispatch xmlns="http://exist.sourceforge.net/NS/exist">
    <forward url="{$exist:controller}/rest2/api.xq">
      {
        (: we currently need this workaround here as Jetty snatches all OPTIONS requests before they can be parsed by roaster :)
        if ( request:get-method() = ('options', 'OPTIONS') and $config:configFile//config:origin = request:get-header('origin') )
        then (
          <set-header name="Access-Control-Allow-Origin" value="{ request:get-header('origin') }" />,
          <set-header name="Access-Control-Allow-Methods" value="GET, PUT, POST, PATCH, OPTIONS, HEAD" />,
          <set-header name="Access-Control-Allow-Headers" value="Authorization, Content-Type" />,
          <set-header name="Access-Control-Allow-Credentials" value="true" />
        )
        else ()
      }
    </forward>
  </dispatch>

(: global index.html :)
else if ( $exist:resource = '' ) then
  <dispatch xmlns="http://exist.sourceforge.net/NS/exist">
    <view>
      <forward url="{$exist:controller}/index.html" method="get" />
      <forward url="{$exist:controller}/modules/view.xql">
        {
          for $header in $config:configFile//config:header
            return <set-header>{ $header/@* }</set-header>
        }
      </forward>
    </view>
    <error-handler>
      <forward url="{$exist:controller}/templates/error-page.html" method="get"/>
      <forward url="{$exist:controller}/renderers/error.xql"/>
    </error-handler>
  </dispatch>

(: admin pages :)
else if ( ends-with($exist:resource, ".html") and contains($exist:path, '/admin/') ) then
  <dispatch xmlns="http://exist.sourceforge.net/NS/exist">
    <view>
      <forward url="{$exist:controller}/admin/view.xql">
        <set-header name="Cache-Control" value="no-cache"/>
      </forward>
    </view>
    <error-handler>
      <forward url="{$exist:controller}/templates/error-page.html" method="get"/>
      <forward url="{$exist:controller}/renderers/error.xql"/>
    </error-handler>
  </dispatch>
(: view.html :)
else if ( $exist:resource = "view.html" ) then
  <dispatch xmlns="http://exist.sourceforge.net/NS/exist">
    <view>
      <forward url="{$exist:controller}/renderers/view.xql" method="{request:get-method()}">
        {
          for $header in $config:configFile//config:header
            return <set-header>{ $header/@* }</set-header>
        }
      </forward>
    </view>
    <error-handler>
      <forward url="{$exist:controller}/templates/error-page.html" method="get"/>
      <forward url="{$exist:controller}/renderers/error.xql" />
    </error-handler>
  </dispatch>
(: addins//*.html :)
else if ( ends-with($exist:resource, ".html") and contains($exist:path, '/addins/') ) then
  let $addin := $exist:path => substring-after('addins/') => substring-before('/')
    , $renderer := $exist:controller || '/addins/' || $addin || '/renderer.xql'
  return
  <dispatch xmlns="http://exist.sourceforge.net/NS/exist">
    <view>
      <forward url="{$renderer}" method="{request:get-method()}">
        {
          for $header in $config:configFile//config:header
            return <set-header>{ $header/@* }</set-header>
        }
      </forward>
    </view>
    <error-handler>
      <forward url="{$exist:controller}/templates/error-page.html" method="get"/>
      <forward url="{$exist:controller}/renderers/error.xql"/>
    </error-handler>
  </dispatch>
(: index.html, search.html, start.html :)
else if ( $exist:resource = ('index.html', 'search.html', 'start.html') ) then
  <dispatch xmlns="http://exist.sourceforge.net/NS/exist">
    <view>
      <forward url="{$exist:controller}/renderers/function.xql" method="{request:get-method()}">
        {
          for $header in $config:configFile//config:header
            return <set-header>{ $header/@* }</set-header>
        }
      </forward>
    </view>
    <error-handler>
      <forward url="{$exist:controller}/templates/error-page.html" method="get"/>
      <forward url="{$exist:controller}/renderers/error.xql"/>
    </error-handler>
  </dispatch>
(: other HTML :)
else if ( ends-with($exist:resource, ".html") ) then
  <dispatch xmlns="http://exist.sourceforge.net/NS/exist">
    <view>
      <forward url="{$exist:controller}/modules/view.xql" method="{ request:get-method() }">
        {
          for $header in $config:configFile//config:header
            return <set-header>{ $header/@* }</set-header>
        }
      </forward>
    </view>
    <error-handler>
      <forward url="{$exist:controller}/templates/error-page.html" method="get"/>
      <forward url="{$exist:controller}/renderers/error.xql"/>
    </error-handler>
  </dispatch>

(: generic resources :)
else if ( contains($exist:path, "/$shared/") ) then
  <dispatch xmlns="http://exist.sourceforge.net/NS/exist">
    <forward url="{$exist:controller}/resources/{substring-after($exist:path, '/$shared/')}">
      {
        for $header in $config:configFile//config:header
          return <set-header>{ $header/@* }</set-header>
      }
    </forward>
  </dispatch>
(: instance specific resources :)
else if ( contains($exist:path, "/$global/") ) then
  <dispatch xmlns="http://exist.sourceforge.net/NS/exist">
    <!-- cannot use an absolute path here as absolutes paths are resolved _relative to the request path_… -->
    <forward url="../../../../wdb-data/editions/resources/{substring-after($exist:path, '/$global/')}">
      {
        for $header in $config:configFile//config:header
          return <set-header>{ $header/@* }</set-header>
      }
    </forward>
  </dispatch>
(: XQueries that are called directly are handled without additional renderers :)
else if ( ends-with($exist:path, ".xql") or ends-with($exist:path, ".xq") ) then
  <dispatch xmlns="http://exist.sourceforge.net/NS/exist">
    <set-header name="Cache-Control" value="no-cache"/>
    <set-attribute name="app-root" value="{$exist:prefix}{$exist:controller}"/>
  </dispatch>

(: everything else is passed through :)
else
  <dispatch xmlns="http://exist.sourceforge.net/NS/exist">
    <cache-control cache="yes"/>
    <set-header name="Cache-Control" value="max-age=604800, must-revalidate"/>
  </dispatch>
