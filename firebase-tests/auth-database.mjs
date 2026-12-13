import assert from 'node:assert/strict';
import {initializeApp,deleteApp} from 'firebase/app';
import {getAuth,connectAuthEmulator,signInWithEmailAndPassword,signOut} from 'firebase/auth';
import {getDatabase,connectDatabaseEmulator,ref,get,query,orderByChild,startAt,endAt,limitToLast} from 'firebase/database';

const app = initializeApp({
  apiKey:'demo-api-key', projectId:'demo-smart-water-monitor',
  databaseURL:'https://demo-smart-water-monitor-default-rtdb.firebaseio.com',
});
const auth = getAuth(app);
connectAuthEmulator(auth,'http://127.0.0.1:9099',{disableWarnings:true});
const database = getDatabase(app);
connectDatabaseEmulator(database,'127.0.0.1',9000);
try {
  const result = await signInWithEmailAndPassword(auth,'flutter-smoke@example.test','LocalDemoOnly123!');
  assert.equal(result.user.emailVerified,true);
  const latest = ref(database,'devices/flutter_smoke/latest');
  assert.equal((await get(latest)).val().ph,7.2);
  const history = query(ref(database,'devices/flutter_smoke/history'), orderByChild('timestamp'),
    startAt(Date.now()-86400000), endAt(Date.now()),limitToLast(10000));
  assert.equal((await get(history)).val().smoke.temperature,27);
  await signOut(auth);
  assert.equal(auth.currentUser,null);
  await assert.rejects(get(latest),/permission.denied/i);
  console.log('PASS: Auth Emulator, verified member, latest, bounded history, logout, denied read.');
} finally {
  await deleteApp(app);
}
