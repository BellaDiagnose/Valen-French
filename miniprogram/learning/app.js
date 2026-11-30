const E=require('./engine'),P=require('./planner'),R=require('./recall');
const W=require('./words'),S=require('./science'),M=E.catalog(W,S),order=['enavant','simple','bio','chem'];
function create(storage){
 let db=storage.load(),state={page:'home',module:'enavant',tab:'card',index:0,flip:false,queue:null,task:null,filter:'due',limit:30,way:'choice',inputMode:'keyboard',seconds:3,config:false,question:null,asked:[],chapter:'',verb:0,tense:0,answer:'',ink:[],notice:'',detail:null};
 if(!db||db.version!==3){db={version:3,student:'Bella',profiles:{Bella:E.freshProfile(),Valen:E.freshProfile()}};db.profiles.Valen.settings.dailyMinutes=20;db.profiles.Valen.settings.targetStage='Primary';}
 for(const name of ['Bella','Valen'])P.hydrate(db.profiles[name],name);
 const profile=()=>db.profiles[db.student],persist=()=>storage.save(db),items=m=>[...m.points,...m.formulas],item=id=>order.flatMap(id=>items(M[id])).find(x=>x.id===id);
 function migrate(raw){if(db.migration)return;const mem=raw.french||{},science=raw.science||{},p=db.profiles.Bella;for(const m of order.map(id=>M[id]))for(const i of items(m)){const old=m.type==='french'?mem[i.id]:science[i.kind==='formula'?'f'+i.rawId:i.sourceId];if(old&&Number.isInteger(old.stage)&&old.stage>=0&&old.stage<=7&&!p.memory[i.id])p.memory[i.id]={...old};}db.migration={time:Date.now(),version:1};persist();}
 function deck(){const m=M[state.module];if(state.queue)return state.queue.map(item).filter(Boolean);if(state.tab==='reference'&&m.type==='science')return m.formulas;const remaining=E.remaining(m,profile());return remaining.map(item).filter(Boolean);}
 function question(){state.question=E.question(M[state.module],{way:state.way,kind:state.quizKind||'point',seen:state.asked,candidateIds:state.queue});state.answer='';state.ink=[];if(state.question){state.question.version=(state.questionSerial||0)+1;state.questionSerial=state.question.version;state.asked.push(state.question.item.id);}}
 function advance(event){if(state.task)P.advance(profile(),state.task,event,M);persist();}
 function submit(){const q=state.question;if(!q||q.answered)return;if(state.inputMode==='handwriting'&&state.way==='recall'){if(!state.ink.length){state.notice='请先手写答案';return;}q.answered=true;q.verdict='pending';E.logEvent(profile(),q.item,{origin:'quiz',assessment:'pending',method:'handwriting',dimension:'expression',verdict:'pending',answer:'手写待核对',ink:state.ink});persist();return;}const verdict=R.judge(state.answer,q.answer,q.kind);if(verdict==='empty'){state.notice='先写出答案';return;}q.answered=true;q.verdict=verdict;E.rate(profile(),q.item,verdict==='right'||verdict==='near',Date.now(),'quiz',{verdict,method:'recall',assessment:'objective',answer:state.answer});advance(profile().events[profile().events.length-1]);}
 function dispatch(action,value){state.notice='';const m=M[state.module],p=profile();switch(action){
 case 'home':state.page='home';state.task=null;break;
 case 'settings':state.page='settings';break;
 case 'profile':if(['Bella','Valen'].includes(value)){db.student=value;state.task=null;state.queue=null;state.question=null;state.page='settings';}break;
 case 'minutes':p.settings.dailyMinutes=Math.max(10,Math.min(60,Number(value)||30));P.daily(p,M,Date.now(),true);break;
 case 'module':if(M[value]){state.module=value;state.page='study';state.tab='card';state.queue=null;state.index=0;state.task=null;}break;
 case 'tab':state.tab=value;state.index=0;state.queue=null;state.detail=null;if(value==='quiz'){state.asked=[];question();}break;
 case 'task':{const t=P.daily(p,M).tasks.find(t=>t.id===value);if(!t||t.status==='completed')break;state.module=t.moduleId;state.task=t.id;state.queue=t.itemIds.filter(id=>!t.evidence.some(e=>e.itemId===id));state.page='study';state.index=0;state.flip=false;state.tab=t.activity==='quiz'?'quiz':t.activity==='expression'?'explain':'card';state.way='recall';if(state.tab==='quiz')question();break;}
 case 'flip':state.flip=!state.flip;break;
 case 'prev':state.index=Math.max(0,state.index-1);state.flip=false;break;
 case 'next':state.index++;state.flip=false;break;
 case 'remember':case 'forget':{const i=deck()[state.index];if(i){E.rate(p,i,action==='remember');advance(p.events[p.events.length-1]);state.index++;state.flip=false;}break;}
 case 'bucket':state.filter=value;state.limit=30;break;
 case 'more':state.limit+=30;break;
 case 'browse':state.queue=E.groups(m,p)[state.filter].map(i=>i.id);state.index=Math.max(0,state.queue.indexOf(value));state.tab='card';state.flip=false;break;
 case 'detail':state.detail=item(value)||null;break;
 case 'config':state.config=!state.config;break;
 case 'way':state.way=value;state.seconds=value==='recall'?15:3;question();break;
 case 'quizKind':state.quizKind=value;question();break;
 case 'inputMode':state.inputMode=value;break;
 case 'seconds':state.seconds=Math.max(1,Math.min(300,Number(value)||15));break;
 case 'answer':state.answer=String(value);break;
 case 'ink':state.ink=Array.isArray(value)?value:[];break;
 case 'submit':submit();break;
 case 'choice':{const q=state.question;if(!q||q.answered)break;q.answered=true;q.verdict=value===q.item.id?'right':'wrong';E.rate(p,q.item,q.verdict==='right',Date.now(),'quiz',{assessment:'objective',method:'recognition',verdict:q.verdict,answer:value});advance(p.events[p.events.length-1]);break;}
 case 'nextQuestion':question();break;
 case 'timeout':if(state.question&&!state.question.answered){if(state.answer.trim()||state.ink.length)submit();else{state.question.answered=true;state.question.verdict='skipped';}}break;
 case 'explain':state.detail=item(value)||deck()[state.index];state.tab='explain';break;
 case 'saveExplanation':{const i=state.detail||deck()[0];if(i&&state.answer.trim()){const e=E.logEvent(p,i,{origin:'expression',method:'free-explanation',assessment:'pending',dimension:'expression',verdict:'pending',answer:state.answer});advance(e);state.notice='解释已保存，待核对';}break;}
 case 'retest':{const i=state.detail||deck()[state.index];if(i){state.queue=[i.id];state.tab='quiz';state.way='recall';state.asked=[];question();}break;}
 case 'verb':state.verb=Number(value);break;case 'tense':state.tense=Number(value);break;
 case 'analytics':state.page='analytics';break;
 case 'import':{const data=typeof value==='string'?JSON.parse(value):value,v=P.validateArchive(data,M);if(!v.ok)throw Error(v.error);db.profiles[v.learner]=v.profile;break;}
 }if(action==='answer'||action==='ink')return null;persist();return view();}
 function analytics(){const p=profile(),events=p.events.slice(-500),buckets=Array.from({length:8},(_,i)=>({label:i===7?'长期':(i+1)+'档',n:0}));Object.values(p.memory).forEach(r=>{if(buckets[r.stage])buckets[r.stage].n++;});const curve=['<1天','1–2天','2–4天','4–8天','8–31天','31天+'].map(label=>({label,n:0,right:0})),previous=new Map();for(const e of p.events){const id=e.itemId||e.id,prev=previous.get(id);if(prev!=null&&e.assessment==='objective'&&!e.hintUsed&&['recall','dictation'].includes(e.method)){const gap=(e.time-prev)/E.DAY,k=gap<1?0:gap<2?1:gap<4?2:gap<8?3:gap<31?4:5;curve[k].n++;if(e.verdict==='right')curve[k].right++;}if(['self','objective'].includes(e.assessment))previous.set(id,e.time);}const max=Math.max(1,...buckets.map(b=>b.n));return {curve:curve.map(c=>({...c,percentage:c.n?Math.round(c.right/c.n*100):null})),stages:buckets.map(b=>({...b,width:b.n/max*100})),pending:events.filter(e=>e.assessment==='pending').length,due:order.reduce((n,id)=>n+E.groups(M[id],p).due.length,0),recent:events.slice(-30).reverse().map(e=>({...e,label:item(e.itemId)?.cn||e.itemId,result:e.assessment==='pending'?'待核对':e.verdict==='right'?'正确':e.verdict==='near'?'近似正确':e.verdict==='wrong'?'错误':'自评'}))};}
 function view(){const p=profile(),m=M[state.module],plan=P.daily(p,M),d=deck(),card=d[state.index],eng=state.flip,grammar=m.id==='simple'?W.grammarSimple:W.grammarEnavant.points.map(x=>({lesson:x.unit,topic:x.title,points:[x.cn]}));return {...state,student:db.student,minutes:p.settings.dailyMinutes,title:m.name,modules:order.map(id=>({id,name:M[id].name,code:M[id].code,total:items(M[id]).length,studied:items(M[id]).filter(i=>p.memory[i.id]).length,due:E.groups(M[id],p).due.length})),tasks:plan.tasks.map(t=>({...t,done:P.count(t)})),card:card?{...card,title:card.fr||(eng?card.en:card.cn),subtitle:card.fr?card.cn:(eng?card.cn:card.en),definition:eng?card.defEn:card.defCn,expression:eng?card.exprEn:card.expr,note:eng?card.noteEn:card.noteCn,stage:E.stage(p.memory[card.id])}:null,grammar:m.type==='french'?grammar:[],points:m.points.slice(0,state.limit),groups:Object.entries(E.groups(m,p)).map(([id,list])=>({id,label:{due:'到期',learning:'学习中',fresh:'新卡',graduated:'长期'}[id],count:list.length})),list:E.groups(m,p)[state.filter].slice(0,state.limit).map(i=>({...i,label:i.fr||i.cn,stage:E.stage(p.memory[i.id])})),verbs:W.verbs.map(v=>v.name),tenses:W.tenseNames,verbForms:W.verbs[state.verb]?.tenses[W.tenseNames[state.tense]]||[],analytics:analytics(),q:state.question?{...state.question,prompt:state.question.prompt}:null};}
 return {dispatch,view,migrate,archive:()=>P.archive(profile(),db.student),snapshot:()=>({summary:analytics(),minutes:profile().settings.dailyMinutes,events:profile().events.slice(-60).map(e=>({itemId:e.itemId,method:e.method,verdict:e.verdict,assessment:e.assessment,hintUsed:e.hintUsed}))}),db:()=>db};
}
module.exports={create,E,P,M};
