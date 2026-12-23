import * as chai from "chai";
import { expect, request } from "./chai-setup.js";

const baseUrl = "http://localhost:8080/exist/apps/edoc/api/v2";
const unsupportedResourceContentType = "application/json";

const defaultResourcePath = "/edition";

function uniqueSuffix() {
  return `${Date.now()}-${Math.floor(Math.random() * 100000)}`;
}

/**
 * @param {import("superagent/lib/node").Request} req
 * @param {string} path
 * @param {string} name
 * @param {string} xml
 */
function uploadResourceMultipart( req, path, name, xml, extraFields = {} ) {
  req.set("Content-Type", "multipart/form-data");

  let multipartReq = req.field("path", path);
  
  for ( const [key, value] of Object.entries(extraFields) ) {
    multipartReq = multipartReq.field(key, String(value));
  }

  return multipartReq.attach("file", Buffer.from(String(xml), "utf8"), name);
}

/**
 * @param {ChaiHttp.Agent} agent
 * @param {string} user
 * @param {string} password
 */
function loginAs( agent, user, password ) {
  return agent.post("/login")
    .set("Content-Type", "multipart/form-data")
    .field("user", user)
    .field("password", password)
    .then( ( res ) => {
      if ( res.statusCode !== 200 && res.statusCode !== 401 ) {
        let log = res.body === 'object' && !Buffer.isBuffer(res.body) ? res.body : JSON.parse(res.text || res.body.toString());
        console.log("received code " + res.statusCode);
        console.log(log);
      }
      // some tests use unprivileged or wrong credentials to test security; hence, a 401 is acceptable here
      // and it seems that roaster in some cirsumstances produces 500 if the user is already logged in
      // expect([200, 401]).to.include(res.statusCode);
      return res;
    });
}

/**
 * @param {ChaiHttp.Agent} agent
 */
function loginAsAdmin( agent ) {
  return loginAs(agent, "admin", "admin");
}

/**
 * @param {ChaiHttp.Agent} agent
 * @param {string} sharedProjectId
 * @param {string} sharedCollection
 */
function ensureSharedProject( agent, sharedProjectId, sharedCollection ) {
  return request.execute(baseUrl)
    .get(`/projects/${sharedProjectId}`)
    .set("Accept", "application/xml")
    .then((res) => {
      if (res.status === 200) {
        return res;
      }

      if (res.status === 404) {
        return loginAsAdmin(agent)
          .then(() => {
            return agent.put(`/projects/data/subprojects/${sharedProjectId}`)
              .set("Content-Type", "application/json")
              .send({
                title: `Shared resource tests ${sharedProjectId}`,
                short: "Created by mocha",
                collection: sharedCollection
              });
          })
          .then((createRes) => {
            // if ( createRes.statusCode == 404 ) { console.log(res.text); }
            expect([201, 409]).to.include(createRes.status);
            return createRes;
          });
      }

      throw new Error(`Unexpected status while checking shared project: ${res.status}`);
    });
}

export {
  baseUrl,
  defaultResourcePath,
  ensureSharedProject,
  loginAs,
  loginAsAdmin,
  uniqueSuffix,
  unsupportedResourceContentType,
  uploadResourceMultipart
};
