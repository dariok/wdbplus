import * as chai from "chai";
import { default as chaiHttp, request as httpRequest } from "chai-http";

chai.use(chaiHttp);

export const expect = chai.expect;
export const request = httpRequest;
