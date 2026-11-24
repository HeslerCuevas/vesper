import type { DigestRequest } from '../contracts/digest';

/** Payload of the asynchronous Lambda invocation that starts a digestion. */
export interface ConductorEvent {
  jobId: string;
  request: DigestRequest;
}
