import {readFile} from 'node:fs/promises';
import {before, after, beforeEach, test} from 'node:test';
import {initializeTestEnvironment, assertFails, assertSucceeds} from '@firebase/rules-unit-testing';

let env;
const reading = () => ({timestamp:Date.now(), ph:7.2, temperature:27, phSensorOk:true, temperatureSensorOk:true});
const db = (uid, verified=true) => uid ? env.authenticatedContext(uid, {email_verified:verified}).database() : env.unauthenticatedContext().database();
before(async () => {
  env = await initializeTestEnvironment({projectId:'demo-smart-water-monitor', database:{host:'127.0.0.1',port:9000,rules:await readFile(new URL('../database.rules.json', import.meta.url),'utf8')}});
});
beforeEach(async () => {
  await env.clearDatabase();
  await env.withSecurityRulesDisabled(async ctx => ctx.database().ref().set({
    deviceMembers:{water_monitor_001:{owner:true}},
    deviceWriters:{water_monitor_001:{sensor:true}},
    devices:{water_monitor_001:{latest:reading(),history:{existing:reading()}}}
  }));
});
after(async () => {await env?.cleanup();});
test('verified device member reads latest', async () => {
  await assertSucceeds(db('owner').ref('devices/water_monitor_001/latest').once('value'));
});
test('anonymous, outsider and unverified account cannot read', async () => {
  for (const client of [db(null), db('outsider'), db('owner',false)]) {
    await assertFails(client.ref('devices/water_monitor_001/latest').once('value'));
  }
});
test('membership cannot be self-granted and writer identities cannot be listed', async () => {
  await assertFails(db('outsider').ref('deviceMembers/water_monitor_001/outsider').set(true));
  await assertFails(db('owner').ref('deviceWriters').once('value'));
  await assertFails(db('owner').ref('deviceWriters/water_monitor_001/owner').set(true));
});
test('member cannot forge telemetry', async () => {
  await assertFails(db('owner').ref('devices/water_monitor_001/latest').set(reading()));
});
test('writer can write its own device only', async () => {
  await assertSucceeds(db('sensor').ref('devices/water_monitor_001/latest').set(reading()));
  await assertFails(db('sensor').ref('devices/other/latest').set(reading()));
});
test('malformed readings, unknown fields and stale timestamps rejected', async () => {
  for (const value of [{...reading(),ph:15},{...reading(),timestamp:1},{...reading(),timestamp:Date.now()+0.5},{...reading(),extra:true},{...reading(),phSensorOk:'true'},{timestamp:Date.now(),phSensorOk:true,temperatureSensorOk:false}]) {
    await assertFails(db('sensor').ref('devices/water_monitor_001/latest').set(value));
  }
});
test('failed sensors may omit measurements', async () => {
  await assertSucceeds(db('sensor').ref('devices/water_monitor_001/latest').set({timestamp:Date.now(),phSensorOk:false,temperatureSensorOk:false}));
});
test('history is append only and cannot be deleted', async () => {
  const history = db('sensor').ref('devices/water_monitor_001/history');
  await assertSucceeds(history.child('new').set(reading()));
  await assertFails(history.child('existing').set(reading()));
  await assertFails(history.child('existing').remove());
});
test('history requires bounded timestamp query', async () => {
  const history = db('owner').ref('devices/water_monitor_001/history');
  await assertFails(history.once('value'));
  await assertFails(history.orderByChild('timestamp').limitToLast(10001).once('value'));
  await assertSucceeds(history.orderByChild('timestamp').startAt(0).endAt(Date.now()+1000).limitToLast(10000).once('value'));
});
test('settings validate membership, thresholds and unknown fields', async () => {
  const value = {farmMode:'fish',phMin:6.5,phMax:8.5,temperatureMin:25,temperatureMax:30,notificationEnabled:true};
  await assertSucceeds(db('owner').ref('devices/water_monitor_001/settings').set(value));
  await assertFails(db('outsider').ref('devices/water_monitor_001/settings').set(value));
  await assertFails(db('owner').ref('devices/water_monitor_001/settings').set({...value,phMin:10}));
  await assertFails(db('owner').ref('devices/water_monitor_001/settings').set({...value,extra:true}));
});
