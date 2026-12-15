import {createServer} from 'node:http'
import {readFileSync,writeFileSync,existsSync} from 'node:fs'
import {join} from 'node:path'
import {homedir} from 'node:os'
import {createCipheriv,createDecipheriv,randomBytes,scryptSync,createHash} from 'node:crypto'
import {DatabaseSync} from 'node:sqlite'

const previous=join(homedir(),'.stocklink-demo.db')
const location=process.env.STOCK_DB || (existsSync(previous)?previous:join(homedir(),'.stocklink.db'))
const db = new DatabaseSync(location)
const keyFile=process.env.STOCK_DOCUMENT_KEY_FILE || join(homedir(),'.stocklink-document-key')
function documentKey() {
    if (!existsSync(keyFile)) writeFileSync(keyFile,randomBytes(32),{flag:'wx',mode:0o600})
    return readFileSync(keyFile)
}
function seal(image) {
    const iv=randomBytes(12)
    const cipher=createCipheriv('aes-256-gcm',documentKey(),iv)
    const bytes=Buffer.concat([cipher.update(image,'base64'),cipher.final()])
    return Buffer.concat([iv,cipher.getAuthTag(),bytes]).toString('base64')
}
function openDocument(value) {
    const bytes=Buffer.from(value,'base64')
    const cipher=createDecipheriv('aes-256-gcm',documentKey(),bytes.subarray(0,12))
    cipher.setAuthTag(bytes.subarray(12,28))
    return Buffer.concat([cipher.update(bytes.subarray(28)),cipher.final()]).toString('base64')
}
db.exec('CREATE TABLE IF NOT EXISTS market(id INTEGER PRIMARY KEY, body TEXT)')
const roles = ['shopkeeper','company','wholesaler','transporter']
const categories = ['Groceries','Apparel','Home & Kitchen','Electronics','Packaging']
const freight = Number(process.env.FREIGHT ?? 850)
const id = () => randomBytes(24).toString('hex')
const hash = value => createHash('sha256').update(value).digest('hex')
const money = value => 'PKR '+value.toLocaleString('en-US',{maximumFractionDigits:2})
const now = () => new Date().toISOString()
function check(ok, message='Access denied') {
    if (!ok) throw Error(message)
}
function account(email, role, password, status='approved') {
    const salt = id()
    return {email,role,status,salt,password:scryptSync(password,salt,32).toString('hex'),
        name:email.split('@')[0],business:email.split('@')[0],city:'',address:'',
        phone:'',saved:[],cart:{},notes:[],marks:[],refusals:0}
}
function loadMarket() {
    const row=db.prepare('SELECT body FROM market WHERE id=1').get()
    if (!row) return {version:2,users:{},products:{},orders:{},cases:[],sessions:{}}
    const state=JSON.parse(row.body)
    if (state.version) return state

    // Only the old installer created this complete group of seven accounts.
    const legacy=new Set([...roles,'global','pending','admin'].map(name=>name+'@stocklink.pk'))
    if ([...legacy].every(email=>Object.hasOwn(state.users,email))) {
        for (const email of legacy) delete state.users[email]
        for (const [key,email] of Object.entries(state.sessions)) {
            if (legacy.has(email)) delete state.sessions[key]
        }
        for (const [sku,p] of Object.entries(state.products)) {
            if (legacy.has(p.seller)) delete state.products[sku]
        }
        for (const user of Object.values(state.users)) {
            user.saved=user.saved.filter(sku=>state.products[sku])
            for (const sku in user.cart) if (!state.products[sku]) delete user.cart[sku]
        }
        for (const [key,o] of Object.entries(state.orders)) {
            if (legacy.has(o.seller)&&legacy.has(o.buyer)) delete state.orders[key]
            else if (legacy.has(o.driver)&&o.status==='dispatched') {
                delete o.driver
                o.status='confirmed'
                o.progress=0
            }
        }
        state.cases=state.cases.filter(c=>!legacy.has(c.owner))
    }
    state.version=2
    return state
}
function risk(user) {
    const n=user.marks.reduce((sum,m)=>sum+m.points,0)
    return n+' points · '+(n>=5?'Critical warning':n>=3?'Moderate risk':n?'Low risk':'Good standing')+
        (user.refusals>=3?' · Refusal warning':'')
}
function amount(p,q) {
    return Math.round(p.price*q*(q>=p.tier?100-p.discount:100))/100
}
function handle(state,f,token) {
    const {users,products,orders,cases,sessions}=state
    const rows=[]
    const title=text=>rows.push({title:text})
    const line=text=>rows.push({text})
    const field=(key,label,value='')=>rows.push({key,label,value:String(value)})
    const buttons=(...labels)=>rows.push({buttons:labels})
    const go=(label,page,target='')=>rows.push({label,page,target})
    const select=(key,options)=>rows.push({key,options})
    const notify=(user,text)=>user?.notes.unshift({text:now()+' · '+text,read:false})
    const broadcast=(role,text)=>Object.values(users).filter(u=>u.role===role&&u.status==='approved').forEach(u=>notify(u,text))
    const required=key=>{
        const value=f[key]?.trim()
        check(value && value.length<=300,'Check '+key)
        return value
    }
    const number=(key,min=1,max=1000000)=>{
        const value=Number(required(key))
        check(Number.isInteger(value)&&value>=min&&value<=max,'Check '+key)
        return value
    }
    let {page='Home',target='',action:a=''}=f
    let u=users[sessions[hash(token)]]
    const result=()=>({rows,page,target})
    check(Object.values(f).every(value=>typeof value==='string'),'Invalid form')
    if(a==='Sign out') {
        delete sessions[hash(token)]
        u=null
    }
    if(!u) {
        const email=f.email?.trim().toLowerCase()
        if(a==='Register') {
            check(typeof email==='string'&&roles.includes(f.role)&&/^[\w.+-]+@[\w.-]+\.\w+$/.test(email)&&!users[email],'Check role or email')
            check(required('password').length>=8,'Use at least eight characters')
            const user=account(email,f.role,f.password,'pending')
            for(const key of ['name','business','city','address','phone']) user[key]=required(key)
            check(f.document?.startsWith('/9j/')||f.document?.startsWith('iVBOR'),'Attach a JPEG or PNG')
            user.document=seal(f.document)
            users[email]=user
            broadcast('admin','Review '+email)
        }
        if(a==='Request reset') {
            if(users[email]) {
                const code=id()
                users[email].reset={digest:hash(code),expires:Date.now()+600000}
                console.log('Local reset for',email,code)
            }
            line('Contact the server administrator for your ten-minute reset code.')
        }
        if(a==='Reset password') {
            const user=users[email]
            check(user?.reset?.expires>Date.now()&&user.reset.digest===hash(required('code'))&&required('password').length>=8,'Check code and password')
            user.salt=id()
            user.password=scryptSync(f.password,user.salt,32).toString('hex')
            delete user.reset
            for(const key in sessions) if(sessions[key]===email) delete sessions[key]
            page='Login'
        }
        if(['Sign in','Register'].includes(a)) {
            u=users[email]
            required('password')
            check(u&&scryptSync(f.password,u.salt,32).toString('hex')===u.password,'Invalid sign-in')
            token=id()
            sessions[hash(token)]=email
            return {...handle(state,{},token),token}
        }
        if(page==='Role') {
            select('role',roles)
            go('Continue','Business')
        } else if(page==='Business') {
            for(const key of ['email','password','name','business','phone','city','address']) field(key,key)
            go('Verification','Documents')
        } else if(page==='Documents') {
            rows.push({upload:({company:'Company certificate',transporter:'Driving licence',wholesaler:'Trade licence',shopkeeper:'Shop registration'})[f.role]})
            buttons('Register')
        } else if(page==='Reset') {
            field('email','Email')
            buttons('Request reset')
            field('code','Reset code')
            field('password','New password')
            buttons('Reset password')
        } else {
            page='Login'
            title('Wholesale marketplace')
            field('email','Email')
            field('password','Password')
            buttons('Sign in')
            go('Register a business','Role')
            go('Forgot password','Reset')
        }
        return result()
    }
    const me=u.email, admin=u.role==='admin', driver=u.role==='transporter'
    const buy=['shopkeeper','wholesaler'].includes(u.role)
    const sell=['company','wholesaler'].includes(u.role)
    const approved=u.status==='approved'
    const available=p=>p&&!p.removed&&users[p.seller].status==='approved'
    const catalog=Object.values(products).filter(available)
    const own=catalog.filter(p=>p.seller===me)
    const job=o=>o.status==='confirmed'&&o.mode==='Courier'
    const visible=Object.values(orders).filter(o=>admin||o.buyer===me||o.seller===me||driver&&(job(o)||o.driver===me)).reverse()
    const product=products[target]
    const order=visible.find(o=>o.id===target)
    const profile=users[target]
    const ticket=cases.find(c=>c.id===target)
    const add=(p,q)=>{
        check(buy&&p?.sku&&available(p)&&p.seller!==me&&Number.isInteger(q)&&q>=p.moq&&q<=p.stock,'Check MOQ and stock')
        u.cart[p.sku]=q
    }
    const mark=(user,points,reason)=>{
        user.marks.push({points,reason,time:now()})
        notify(user,'Demerit · '+reason)
    }
    if(a==='Update profile') {
        for(const key of ['name','business','phone','city','address']) u[key]=required(key)
    } else if(a==='Read all') u.notes.forEach(n=>n.read=true)
    else if(a.startsWith('Read ')) u.notes[Number(a.slice(5))].read=true
    else if(a==='Appeal'||a==='Submit claim') {
        const appeal=a==='Appeal'
        check(appeal?/^(0|[1-9]\d*)$/.test(target)&&u.marks[target]?.points>0:approved&&order?.buyer===me)
        check(!cases.some(c=>c.owner===me&&c.target===target&&c.status==='pending'),'Already submitted')
        const kind=appeal?'Appeal':required('kind')
        check(appeal||['Return','Fraud'].includes(kind))
        cases.push({kind,target,owner:me,reason:required('reason'),status:'pending',id:id()})
        broadcast('admin',kind+' from '+me)
        page='Profile'
    } else if(a) {
        check(approved)
        if(a==='Add minimum') {
            add(product,product.moq)
            page='Cart'
        } else if(a==='Save'||a==='Unsave') {
            check(buy&&product?.sku)
            u.saved=u.saved.filter(s=>s!==target)
            if(a==='Save'&&available(product)) u.saved.push(target)
        } else if(a==='Clear saved'&&buy) u.saved=[]
        else if(a==='Add saved'&&buy) {
            for(const p of catalog) if(u.saved.includes(p.sku)&&p.stock>=p.moq&&p.seller!==me) add(p,Math.max(p.moq,u.cart[p.sku]||0))
        } else if(a==='Add to cart'||a==='Update quantity') {
            add(product,number('quantity'))
            page='Cart'
        } else if(a==='Remove from cart'&&buy) {
            delete u.cart[target]
            page='Cart'
        } else if(a==='Place orders'&&buy) {
            const mode=required('mode')
            check(['Courier','Pickup'].includes(mode)&&Object.keys(u.cart).length,'Check cart')
            const groups=new Map()
            for(const [sku,q] of Object.entries(u.cart)) {
                const p=products[sku]
                add(p,q)
                if(!groups.has(p.seller)) groups.set(p.seller,[])
                groups.get(p.seller).push({sku,q,name:p.name,total:amount(p,q)})
                p.stock-=q
            }
            for(const [seller,items] of groups) {
                const s=users[seller], fee=mode==='Courier'?freight:0
                const origin=s.address+', '+s.city
                const city=mode==='Courier'?required('destination'):s.city
                const ship=mode==='Courier'?required('street')+', '+city:origin
                const key=id().slice(0,12)
                orders[key]={id:key,buyer:me,seller,items,mode,origin,ship,city,from:s.city,
                    parties:s.business+' ('+seller+') → '+u.business+' ('+me+')',fee,
                    total:items.reduce((sum,i)=>sum+i.total,fee),status:'pending',progress:0,history:[now()+' pending']}
                notify(s,'New order '+key)
            }
            u.cart={}
            page='Orders'
        } else if(['Confirm','Cancel','Accept','Advance','Picked up'].includes(a)&&order) {
            const o=order
            if(a==='Confirm'||a==='Cancel') {
                check(sell&&o.seller===me&&o.status==='pending')
                o.status=a==='Confirm'?'confirmed':'cancelled'
                u.refusals=a==='Cancel'?u.refusals+1:0
                if(a==='Cancel') for(const item of o.items) if(products[item.sku]) products[item.sku].stock+=item.q
                if(job(o)) broadcast('transporter','Available job '+o.id)
            } else if(a==='Accept') {
                check(driver&&job(o))
                o.driver=me
                o.status='dispatched'
            } else {
                if(a==='Picked up') check(o.seller===me&&o.mode==='Pickup'&&o.status==='confirmed')
                else check(driver&&o.driver===me&&o.status==='dispatched')
                o.progress=a==='Picked up'?100:number('progress',o.progress+1,100)
                if(o.progress===100) o.status='delivered'
            }
            const event=o.status+' '+o.progress+'%'
            o.history.push(now()+' '+event)
            notify(users[o.buyer],o.id+' '+event)
            notify(users[o.seller],o.id+' '+event)
        } else if(a==='Publish'&&sell) {
            const p={seller:me}
            for(const k of ['sku','name','brand','category','unit','group','description','highlights','lead','model']) p[k]=required(k)
            check(!products[p.sku]&&categories.includes(p.category),'Check SKU and category')
            p.price=number('price')
            p.stock=number('stock',0)
            p.moq=number('moq')
            p.tier=number('tier',p.moq)
            p.discount=number('discount',0,99)
            products[p.sku]=p
            page='Inventory'
        } else if(sell&&product?.seller===me&&['Update stock','Remove listing'].includes(a)) {
            if(a==='Update stock') product.stock=number('stock',0)
            else product.removed=true
            page='Inventory'
        } else if(admin&&Object.hasOwn(users,target)&&profile.role!=='admin') {
            const reason=required('reason')
            if(a==='Issue points') mark(profile,number('points',1,10),reason)
            else {
                const next={Approve:'approved',Reject:'rejected',Ban:'banned',Reinstate:'approved'}[a]
                check(next&&({pending:['Approve','Reject'],approved:['Ban'],banned:['Reinstate'],rejected:['Approve']})[profile.status].includes(a))
                profile.status=next
                notify(profile,next+' · '+reason)
            }
        } else if(admin&&ticket?.status==='pending') {
            check(['Approve','Reject','Approve +2'].includes(a))
            const owner=users[ticket.owner]
            ticket.status=a==='Reject'?'rejected':'approved'
            ticket.decision=required('reason')
            if(ticket.kind==='Appeal'&&ticket.status==='approved') owner.marks[ticket.target].points=0
            else if(a==='Approve +2') {
                const seller=users[orders[ticket.target].seller]
                check(seller,'Seller account no longer exists')
                mark(seller,2,ticket.decision)
            }
            notify(owner,ticket.kind+' '+ticket.status+' · '+ticket.decision)
        } else check(false)
    }
    if(a && !['Save','Unsave','Update profile','Read all'].includes(a) && !a.startsWith('Read ')) {
        return handle(state,{page,target},token)
    }
    const showOrder=o=>go(o.id+' · '+o.status+' · '+money(o.total),'Order',o.id)
    const offer=p=>go('📦 '+p.name+' · '+money(p.price)+' / '+p.unit+'\n'+users[p.seller].business+' · '+p.stock+' available','Product',p.sku)
    const rfq=(p,q)=>p.sku+' '+p.name+' × '+q+' '+p.unit+' · '+p.seller+' · '+money(amount(p,q))
    if(!approved&&!['Profile','Inbox','Appeal'].includes(page)) page='Home'
    if(page==='Home') {
        title(u.business+' · '+u.role)
        line(u.status+' · '+risk(u))
        go('Profile','Profile')
        go('Inbox ('+u.notes.filter(n=>!n.read).length+')','Inbox')
        buttons('Sign out')
        if(!approved) return result()
        if(admin) {
            const businesses=Object.values(users).filter(user=>user.role!=='admin')
            title(businesses.length+' businesses · '+businesses.filter(b=>b.status==='pending').length+' pending')
            go('Business review & compliance','Businesses')
            title(cases.filter(c=>c.status==='pending').length+' open investigations')
            for(const c of cases) go(c.kind+' · '+c.owner+' · '+c.status,'Review',c.id)
        }
        if(buy) {
            title(visible.filter(o=>o.buyer===me).length+' purchases · '+visible.filter(o=>o.buyer===me&&o.status==='dispatched').length+' in transit')
            for(const name of ['Catalogue','Compare','Cart']) go(name,name)
            go('Saved RFQs ('+u.saved.length+')','Saved')
        }
        if(sell) {
            title(own.length+' listings · '+visible.filter(o=>o.seller===me).length+' incoming orders')
            go('Manage inventory','Inventory')
        }
        if(driver) {
            const done=visible.filter(o=>o.status==='delivered')
            title(visible.filter(job).length+' jobs · '+visible.filter(o=>o.status==='dispatched').length+' active')
            line(done.length+' completed · '+money(done.reduce((n,o)=>n+o.fee,0))+' earned')
        }
        go('Orders ('+visible.length+')','Orders')
        visible.slice(0,4).forEach(showOrder)
    } else if(page==='Inbox') {
        buttons('Read all')
        u.notes.forEach((n,i)=>{line(n.text); if(!n.read) buttons('Read '+i)})
    } else if(page==='Businesses'&&admin) {
        for(const b of Object.values(users)) if(b.role!=='admin') go(b.business+' · '+b.status+' · '+risk(b),'Business review',b.email)
    } else if(page==='Profile'||page==='Business review'&&admin&&profile) {
        const b=page==='Profile'?u:profile
        title(b.email+' · '+b.role+' · '+b.status)
        line(risk(b))
        if(b.document) rows.push({image:openDocument(b.document)})
        for(const key of ['name','business','phone','city','address']) {
            if(b===u) field(key,key,b[key])
            else line(key+' · '+b[key])
        }
        if(b===u) buttons('Update profile')
        else {
            field('reason','Reason')
            buttons(...({pending:['Approve','Reject'],approved:['Ban'],rejected:['Approve'],banned:['Reinstate']})[b.status])
            field('points','Points',1)
            buttons('Issue points')
        }
        b.marks.forEach((m,i)=>{
            line(m.time+' · '+m.points+' points · '+m.reason)
            if(b===u&&m.points) go('Appeal demerit','Appeal',String(i))
        })
        for(const c of cases.filter(c=>c.owner===b.email)) line([c.kind,c.reason,c.status,c.decision].join(' · '))
    } else if(page==='Appeal') {
        field('reason','Appeal reason')
        buttons('Appeal')
    } else if(page==='Review'&&admin&&ticket) {
        line([ticket.owner,ticket.kind,ticket.reason,ticket.status,ticket.decision].join(' · '))
        if(ticket.kind!=='Appeal') showOrder(orders[ticket.target])
        else go('View history','Business review',ticket.owner)
        if(ticket.status==='pending') {
            field('reason','Decision reason')
            buttons('Approve','Reject')
            if(ticket.kind!=='Appeal') buttons('Approve +2')
        }
    } else if(page==='Catalogue'&&buy) {
        field('search','Search products, suppliers or cities',f.search)
        select('category',['All',...categories])
        select('sort',['Featured','Low price','High price','Stock'])
        select('view',['List','Grid'])
        go('Apply','Catalogue')
        const list=catalog.filter(p=>(!f.category||f.category==='All'||p.category===f.category)&&
            [p.name,p.brand,p.category,p.sku,p.seller,users[p.seller].business,users[p.seller].city].join(' ').toLowerCase().includes((f.search||'').toLowerCase()))
        list.sort((x,y)=>f.sort==='Stock'?y.stock-x.stock:f.sort==='Low price'?x.price-y.price:f.sort==='High price'?y.price-x.price:0)
        if(!list.length) line('No matching products')
        list.forEach(offer)
    } else if(page==='Compare'&&buy) {
        for(const group of new Set(catalog.map(p=>p.group))) {
            title(group)
            const offers=catalog.filter(p=>p.group===group).sort((x,y)=>x.price-y.price)
            for(const p of offers) {
                const s=users[p.seller]
                if(p.price===offers[0].price) title('Lowest base price')
                offer(p)
                line([s.role,s.city,risk(s),'MOQ '+p.moq,p.lead,p.discount+'% at '+p.tier].join(' · '))
                if(p.stock>=p.moq&&p.seller!==me) rows.push({minimum:p.sku})
            }
        }
    } else if(page==='Product'&&buy&&available(product)) {
        const p=product,s=users[p.seller]
        title(p.name+' · '+money(p.price)+' / '+p.unit)
        line([p.sku,p.brand,p.category,p.description,p.highlights,p.model,s.business,s.city,p.lead,'MOQ '+p.moq,'Stock '+p.stock,p.discount+'% at '+p.tier].join(' · '))
        buttons(u.saved.includes(target)?'Unsave':'Save')
        const q=Number(f.quantity??u.cart[target]??p.moq)
        field('quantity','Quantity',q)
        go('Estimate','Product',target)
        if(Number.isInteger(q)&&q>=p.moq&&q<=p.stock) {
            line(money(amount(p,q))+' · Save '+money(p.price*q-amount(p,q)))
            rows.push({share:rfq(p,q)})
            if(p.seller!==me) buttons('Add to cart')
        } else line('Quantity outside MOQ or stock')
        title('Related products')
        catalog.filter(x=>x.category===p.category&&x!==p).forEach(offer)
    } else if(page==='Saved'&&buy) {
        const list=catalog.filter(p=>u.saved.includes(p.sku))
        title('MOQ estimate · '+money(list.reduce((n,p)=>n+amount(p,p.moq),0)))
        list.forEach(offer)
        if(list.length) rows.push({share:list.map(p=>rfq(p,p.moq)).join('\n')})
        else line('No available saved products')
        buttons('Clear saved','Add saved')
        go('Cart','Cart')
    } else if(page==='Cart'&&buy) {
        const list=Object.keys(u.cart).map(k=>products[k])
        for(const p of list) go(rfq(p,u.cart[p.sku]),'Edit cart',p.sku)
        if(list.length) {
            const subtotal=list.reduce((n,p)=>n+amount(p,u.cart[p.sku]),0)
            line('Pickup '+money(subtotal)+' · Courier '+money(subtotal+freight*new Set(list.map(p=>p.seller)).size)+' · '+money(freight)+' per seller. No payment collected.')
            select('mode',['Courier','Pickup'])
            field('destination','Delivery city',u.city)
            field('street','Delivery address',u.address)
            buttons('Place orders')
        } else line('Your cart is empty')
    } else if(page==='Edit cart'&&buy&&product) {
        line('MOQ '+product.moq+' · Stock '+product.stock)
        field('quantity','Quantity',u.cart[target])
        buttons('Update quantity','Remove from cart')
    } else if(page==='Inventory'&&sell) {
        go('Create listing','New listing')
        own.forEach(p=>go(p.name+' · '+p.stock,'Stock',p.sku))
    } else if(page==='New listing'&&sell) {
        select('category',categories)
        select('model',['Box','Bottle','Bag'])
        for(const k of ['sku','name','brand','group','price','unit','stock','moq','tier','discount','lead','description','highlights']) field(k,k)
        buttons('Publish')
    } else if(page==='Stock'&&sell&&product?.seller===me) {
        field('stock','Stock',product.stock)
        buttons('Update stock','Remove listing')
    } else if(page==='Orders') visible.forEach(showOrder)
    else if(page==='Order'&&order) {
        const o=order
        title(o.status+' · '+o.mode+' · '+o.progress+'%')
        rows.push({invoice:['Invoice INV-'+o.id,'Order '+o.id,o.parties,'From '+o.origin,'Ship to '+o.ship,
            ...o.items.map(i=>i.sku+' '+i.name+' × '+i.q+' = '+money(i.total)),
            'Freight '+money(o.fee),'Total '+money(o.total)].join('\n')})
        line(o.history.join('\n'))
        if(o.mode==='Courier') {
            line(o.from+' → '+o.city+' · '+(o.driver||'Unassigned'))
            rows.push({route:o.progress,from:o.from,to:o.city})
        }
        if(me===o.seller&&o.status==='pending') buttons('Confirm','Cancel')
        if(me===o.seller&&o.mode==='Pickup'&&o.status==='confirmed') buttons('Picked up')
        if(driver&&job(o)) buttons('Accept')
        if(me===o.driver&&o.status==='dispatched') {
            field('progress','Progress %',Math.min(100,o.progress+25))
            buttons('Advance')
        }
        if(o.buyer===me) {
            select('kind',['Return','Fraud'])
            field('reason','Explain the issue')
            buttons('Submit claim')
        }
    } else check(false)
    if(!rows.length) line('Nothing here yet')
    return result()
}

function transaction(operation) {
    db.exec('BEGIN IMMEDIATE')
    try {
        const state=loadMarket()
        const response=operation(state)
        db.prepare('INSERT OR REPLACE INTO market VALUES(1,?)').run(JSON.stringify(state))
        db.exec('COMMIT')
        return response
    } catch(error) {
        db.exec('ROLLBACK')
        throw error
    }
}
export function closeMarket() {
    db.close()
}

export function request(f,token='') {
    if (!f.action) return handle(loadMarket(),f,token)
    return transaction(state=>handle(state,f,token))
}

// Run once from the trusted server console after verifying the registered owner.
if (process.argv[2]==='promote-admin') {
    transaction(state=>{
        const user=state.users[process.argv[3]?.trim().toLowerCase()]
        check(user?.status==='pending','Choose a pending registration')
        check(!Object.values(state.users).some(u=>u.role==='admin'),'Administrator already exists')
        user.role='admin'
        user.status='approved'
        for (const key in state.sessions) if (state.sessions[key]===user.email) delete state.sessions[key]
    })
} else if(process.env.STOCK_DB!==':memory:' && process.env.STOCK_TEST!=='1') {
    transaction(()=>{})
    createServer(async(req,res)=>{
    try {
        check(req.method==='POST'&&req.headers['content-type']==='application/json')
        let data=''
        req.setEncoding('utf8')
        for await(const chunk of req) {
            data+=chunk
            check(data.length<4000000,'Document too large')
        }
        res.end(JSON.stringify(request(JSON.parse(data),req.headers.authorization)))
    } catch(error) {
        res.end(JSON.stringify({error:error.message}))
    }
    }).listen(8787,'127.0.0.1')
}
