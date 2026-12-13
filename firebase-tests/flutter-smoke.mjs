import {spawn} from 'node:child_process';
const project='demo-smart-water-monitor';
async function post(action,body){
  const response=await fetch(`http://127.0.0.1:9099/identitytoolkit.googleapis.com/v1/accounts:${action}?key=demo-api-key`,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(body)});
  const value=await response.json();if(!response.ok)throw Error(JSON.stringify(value));return value;
}
// Local fake credentials only. These endpoints and namespace are deliberately fixed.
const user=await post('signUp',{email:'flutter-smoke@example.test',password:'LocalDemoOnly123!',returnSecureToken:true});
await post('sendOobCode',{requestType:'VERIFY_EMAIL',idToken:user.idToken});
const codes=await (await fetch(`http://127.0.0.1:9099/emulator/v1/projects/${project}/oobCodes`)).json();
const code=codes.oobCodes.find(c=>c.email==='flutter-smoke@example.test');
if(!code)throw Error('No local verification code');
await post('update',{oobCode:code.oobCode});
const reading={timestamp:Date.now(),ph:7.2,temperature:27,phSensorOk:true,temperatureSensorOk:true};
const response=await fetch(`http://127.0.0.1:9000/.json?ns=${project}-default-rtdb`,{method:'PATCH',headers:{'Content-Type':'application/json',Authorization:'Bearer owner'},body:JSON.stringify({[`deviceMembers/flutter_smoke/${user.localId}`]:true,'devices/flutter_smoke/latest':reading,'devices/flutter_smoke/history/smoke':reading})});
if(!response.ok)throw Error(await response.text());
if (process.argv.includes('--seed-only')) process.exit(0);
const args=['test','--wasm','--no-pub','--platform','chrome','--dart-define=FIREBASE_EMULATORS=true','test/firebase_emulator_smoke_test.dart'];
const proc=process.platform==='win32'
  ? spawn('cmd.exe',['/d','/c','flutter '+args.join(' ')],{cwd:'..',stdio:'inherit',shell:false})
  : spawn('flutter',args,{cwd:'..',stdio:'inherit',shell:false});
proc.on('exit',code=>process.exit(code??1));

