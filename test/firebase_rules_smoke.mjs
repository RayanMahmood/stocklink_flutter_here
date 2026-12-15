// Run with firebase emulators:exec --only firestore --project demo-stocklink "node test/firebase_rules_smoke.mjs"
import assert from 'node:assert/strict';
const host = process.env.FIRESTORE_EMULATOR_HOST;
assert.match(host ?? '', /^(localhost|127\.0\.0\.1):\d+$/);
const project = 'demo-stocklink';
const base = 'http://' + host + '/v1/projects/' + project + '/databases/(default)/documents';
function token(uid) {
  const now = Math.floor(Date.now()/1000);
  const encode = v => Buffer.from(JSON.stringify(v)).toString('base64url');
  return encode({alg:'none',typ:'JWT'}) + '.' + encode({
    aud:project, iss:'https://securetoken.google.com/'+project, sub:uid,
    user_id:uid, iat:now, auth_time:now, exp:now+3600,
    firebase:{sign_in_provider:'password'}
  }) + '.';
}
async function check(uid,path,data,status) {
  const fields = Object.fromEntries(Object.entries(data ?? {}).map(([k,v])=>[k,{stringValue:v}]));
  const response = await fetch(base+'/'+path,{
    method:data ? 'PATCH':'GET',
    headers:{Authorization:'Bearer '+(uid==='owner'?'owner':token(uid)), 'Content-Type':'application/json'},
    body:data ? JSON.stringify({fields}):undefined
  });
  assert.equal(response.status,status,uid+' '+path+' '+await response.text());
}
const user = {uid:'buyer',role:'shopkeeper',approvalStatus:'pending'};
await check('buyer','users/buyer',{...user,approvalStatus:'approved'},403);
await check('buyer','users/buyer',user,200);
await check('buyer','users/buyer',{...user,role:'admin'},403);
await check('other','users/buyer',null,403);
await check('other','admin_logs/fake',{action:'approve'},403);
await check('other','disputes/fake',{status:'approved'},403);
await check('owner','orders/sample',{buyerId:'buyer',sellerId:'seller',status:'pending'},200);
await check('other','orders/sample',null,403);
await check('buyer','orders/sample',null,200);
for (const [uid,url,expected] of [['other','https://example.org/a.jpg',403],['buyer','http://example.org/a.jpg',403],['buyer','https://example.org/a.jpg',200]]) {
  const result = await fetch(base+':commit',{method:'POST',headers:{Authorization:'Bearer '+token(uid),'Content-Type':'application/json'},
    body:JSON.stringify({writes:[{update:{name:'projects/'+project+'/databases/(default)/documents/users/buyer',fields:{profilePhotoUrl:{stringValue:url}}},
    updateMask:{fieldPaths:['profilePhotoUrl']},updateTransforms:[{fieldPath:'updatedAt',setToServerValue:'REQUEST_TIME'}]}]})});
  assert.equal(result.status,expected,await result.text());
}
console.log('Firestore profile, order and administrative checks passed.');

if (process.env.FIREBASE_STORAGE_EMULATOR_HOST) {
  const storage = process.env.FIREBASE_STORAGE_EMULATOR_HOST;
  assert.match(storage, /^(localhost|127\.0\.0\.1):\d+$/);
  const url = 'http://' + storage + '/v0/b/demo-stocklink.appspot.com/o?uploadType=media&name=' +
    encodeURIComponent('user_documents/buyer/profile_photo_1.webp');
  for (const [uid,type,allowed] of [['other','image/webp',false],['buyer','text/plain',false],['buyer','image/webp',true]]) {
    const result = await fetch(url,{method:'POST',headers:{Authorization:'Firebase '+token(uid),'Content-Type':type},body:'test'});
    assert.equal(result.ok,allowed,uid+' '+type+' '+await result.text());
  }
  console.log('Storage upload ownership and content type checks passed.');
}

await check('owner','users/trader',{role:'wholesaler',approvalStatus:'approved'},200);
const path='users/trader/business_entries/receipt_test_0';
async function receipt(uid,expected){
  const fields={amount:{integerValue:'3'}};
  for (const [key,stringValue] of Object.entries({kind:'receipt',day:'2026-12-01',product:'tea',label:'Tea'})) fields[key]={stringValue};
  const response=await fetch(base+':commit',{method:'POST',headers:{Authorization:'Bearer '+token(uid),'Content-Type':'application/json'},
    body:JSON.stringify({writes:[{update:{name:'projects/'+project+'/databases/(default)/documents/'+path,fields},
      updateTransforms:[{fieldPath:'updatedAt',setToServerValue:'REQUEST_TIME'}]}]})});
  assert.equal(response.status,expected,await response.text());
}
await receipt('other',403);
await receipt('trader',200);
await receipt('trader',403);
await check('other',path,null,403);
await check('trader',path,null,200);
await check('owner','users/trader',{role:'wholesaler',approvalStatus:'banned'},200);
await check('trader',path,null,403);
console.log('Business record ownership, suspension and duplicate receipt checks passed.');
