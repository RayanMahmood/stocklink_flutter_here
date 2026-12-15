import assert from 'node:assert/strict'
import {randomBytes} from 'node:crypto'
import {mkdtempSync,rmSync} from 'node:fs'
import {tmpdir} from 'node:os'
import {join} from 'node:path'
import {fileURLToPath} from 'node:url'
import {execFileSync} from 'node:child_process'

const directory=mkdtempSync(join(tmpdir(),'stocklink-'))
process.env.STOCK_DB=join(directory,'test.db')
process.env.STOCK_DOCUMENT_KEY_FILE=join(directory,'test.key')
process.env.STOCK_TEST='1'
const {request,closeMarket}=await import('./market.mjs')
process.on('exit',()=>{
    closeMarket()
    rmSync(directory,{recursive:true,force:true})
})
const call=(token,page,action='',target='',fields={})=>request({page,action,target,...fields},token).rows
const password=randomBytes(24).toString('hex')
const login=name=>request({action:'Sign in',email:name+'@example.invalid',password}).token
const register=(name,role)=>request({action:'Register',name,role,email:name+'@example.invalid',
    password,phone:'123',city:'Lahore',address:'Road',business:name,document:'iVBORw0KGgo='})
assert.throws(()=>login('admin'))
register('admin','shopkeeper')
execFileSync(process.execPath,[fileURLToPath(new URL('./market.mjs',import.meta.url)),'promote-admin','admin@example.invalid'])
const admin=login('admin')
for(const name of ['shopkeeper','company','global','transporter','pending','wholesaler']) {
    register(name,name==='global'?'company':name==='pending'?'shopkeeper':name)
    if(name!=='pending') call(admin,'Business review','Approve',name+'@example.invalid',{reason:'Checked'})
}
const [shop,company,global,driver,pending,whole]=['shopkeeper','company','global','transporter','pending','wholesaler'].map(login)
assert.equal(call(shop,'Catalogue').filter(r=>r.page==='Product').length,0)
for(const [seller,sku,price,name] of [[company,'SL-0','500','Basmati rice'],[global,'SL-1','520','Tea'],[whole,'SL-5','600','Basmati rice']]) {
    call(seller,'New listing','Publish','',{sku,name,price,group:name,brand:'Test',category:'Groceries',unit:'box',
        stock:'200',moq:'5',tier:'20',discount:'10',lead:'2 days',model:'Box',description:name,highlights:name})
}
const has=(rows,text)=>assert.ok(JSON.stringify(rows).includes(text),text)
for(const [token,label] of [[admin,'compliance'],[shop,'Catalogue'],[company,'inventory'],[whole,'inventory'],[driver,'jobs'],[pending,'pending']]) has(call(token,'Home'),label)
assert.throws(()=>call(pending,'Cart','Place orders'))
assert.throws(()=>call(shop,'Businesses'))
assert.throws(()=>call(company,'Cart'))
assert.throws(()=>call(driver,'Inventory'))
const rice=call(shop,'Catalogue','','',{search:'rice',category:'Groceries',sort:'High price'}).filter(r=>r.page==='Product')
assert.deepEqual(rice.map(r=>r.target),['SL-5','SL-0'])
call(shop,'Product','Save','SL-0')
has(call(login('shopkeeper'),'Saved'),'Basmati')
const add=(sku,quantity)=>call(shop,'Product','Add to cart',sku,{quantity})
assert.throws(()=>add('SL-0','4'))
add('SL-0','20')
add('SL-1','5')
const checkout=()=>call(shop,'Cart','Place orders','',{mode:'Courier',street:'Road',destination:'Multan'})
call(global,'Stock','Update stock','SL-1',{stock:'1'})
assert.throws(checkout)
has(call(shop,'Cart'),'9,000')
has(call(company,'Stock','','SL-0'),'200')
call(global,'Stock','Update stock','SL-1',{stock:'200'})
assert.equal(checkout().length,2)
assert.throws(checkout)
has(call(company,'Stock','','SL-0'),'180')
has(call(global,'Stock','','SL-1'),'195')
const key=call(company,'Orders')[0].target
const invoice=call(shop,'Order','',key).find(r=>r.invoice).invoice
has(invoice,key)
has(invoice,'9,850')
has(call(global,'Orders'),'3,450')
call(company,'Order','Confirm',key)
has(call(driver,'Orders'),key)
call(driver,'Order','Accept',key)
assert.throws(()=>call(driver,'Order','Accept',key))
call(driver,'Order','Advance',key,{progress:'100'})
has(call(shop,'Inbox'),'delivered')
call(shop,'Order','Submit claim',key,{kind:'Return',reason:'Damaged'})
const decide=action=>call(admin,'Review',action,call(admin,'Home').find(r=>r.page==='Review'&&r.label.includes('pending')).target,{reason:'Reviewed'})
decide('Approve +2')
has(call(company,'Profile'),'2 points')
call(company,'Appeal','Appeal','0',{reason:'Evidence'})
decide('Approve')
has(call(company,'Profile'),'Good standing')
for(const action of ['Reject','Approve','Ban','Reinstate','Issue points']) {
    call(admin,'Business review',action,'pending@example.invalid',{reason:'Review',points:'5'})
    if(action==='Ban') assert.throws(()=>call(pending,'Product','Save','SL-0'))
}
has(call(pending,'Profile'),'Critical warning')
call(shop,'Home','Sign out')
has(call(shop,'Home'),'Sign in')
console.log('Marketplace workflow assertions passed')
const token=login('shopkeeper')
call(token,'Product','Add to cart','SL-1',{quantity:'6'})
const output=execFileSync(process.execPath,['--input-type=module','-e',
    'import {request} from '+JSON.stringify(new URL('./market.mjs',import.meta.url).href)+
    ';console.log(JSON.stringify(request({page:"Cart"},'+JSON.stringify(token)+')))'],{encoding:'utf8'})
assert.match(output,/SL-1/)
console.log('Session and cart survived a server restart')

const prior=login('pending')
let code
const log=console.log
try {
    console.log=(message,email,value)=>{code=value}
    request({action:'Request reset',page:'Reset',email:'pending@example.invalid'})
} finally {
    console.log=log
}
assert.ok(code)
const change={action:'Reset password',email:'pending@example.invalid',password:'newPassword456',code}
request(change)
assert.throws(()=>request(change))
assert.throws(()=>login('pending'))
has(call(prior,'Home'),'Sign in')
assert.ok(request({...change,action:'Sign in'}).token)
assert.throws(()=>request({action:'Register',role:'admin',email:'admin2@example.com'}))
const pickupBuyer=login('wholesaler')
call(pickupBuyer,'Product','Add to cart','SL-0',{quantity:'5'})
const pickup=call(pickupBuyer,'Cart','Place orders','',{mode:'Pickup'})[0].target
has(call(company,'Order','Confirm',pickup),'Freight PKR 0')
assert.throws(()=>call(driver,'Order','Accept',pickup))
has(call(company,'Order','Picked up',pickup),'delivered')
console.log('Reset, role restriction and pickup assertions passed')
