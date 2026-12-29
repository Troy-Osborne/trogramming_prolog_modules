:- module(examples,[example/2,threshold/3,timer_view/2,motif/1]).
:- use_module(library(apply)).
ports(K-T,port(K,T,unit,scalar,tick,one)).
def(Name,I,O,S,P,B,component(id(Name,1),io(A,C),S,P,sync(tick),B,[])) :-
    maplist(ports,I,A),maplist(ports,O,C).

threshold(Form,C,D) :-
    threshold_body(Form,B),between(-4,4,C),
    memberchk(Form-Base,[tree-1,graph-10,rules-19]),
    Version is Base + (C+9) mod 9,
    def(threshold,[x-i(-4,4)],[on-bool],[],[param(cut,i(-4,4),C)],B,
        component(_,I,S,P,T,B,E)),
    D=component(id(threshold,Version),I,S,P,T,B,E).
threshold_body(tree,tree([bind(hit,bool,gt(in(x),par(cut)))],[],[on-ref(hit)])).
threshold_body(graph,graph([node(hit,bool,gt,[in(x),par(cut)])],[],[on-ref(hit)])).
threshold_body(rules,rules([],[],[on-cases([when(1,gt(in(x),par(cut)),true)],false)])).
example(threshold,D) :- threshold(tree,0,D).
example(veto,D) :-
    def(veto,[x-bool,clear-bool],[on-bool],[],[],
        tree([],[],[on-and(in(x),negate(in(clear)))]),D).
example(latch,D) :-
    def(latch,[set-bool,clear-bool],[on-bool],[slot(bit,bool,false,activity)],[],
        rules([],[bit-cases([when(1,in(set),true),when(2,in(clear),false)],old(bit))],
              [on-cases([],next(bit))]),D).
example(toggle,D) :-
    def(toggle,[pulse-bool],[on-bool],[slot(bit,bool,false,none)],[],
        tree([],[bit-choose(in(pulse),negate(old(bit)),old(bit))],[on-next(bit)]),D).
example(hysteresis,D) :-
    def(hysteresis,[x-i(-4,4)],[on-bool],[slot(bit,bool,false,behavioural)],
        [param(lo,i(-4,0),-1),param(hi,i(1,4),1)],
        rules([],[bit-cases([when(2,gt(in(x),par(hi)),true),
                             when(1,gt(par(lo),in(x)),false)],old(bit))],
              [on-cases([],next(bit))]),D).
example(timer,D) :-
    def(timer,[charge-bool,reset-bool,veto-bool],[on-bool],
        [slot(left,i(0,3),0,activity)],[param(rate,i(1,3),2)],
        rules([],[left-cases([when(3,in(reset),0),when(2,in(veto),old(left)),
                              when(1,in(charge),clip(add(old(left),par(rate)),0,3))],
                             clip(sub(old(left),1),0,3))],
              [on-cases([when(1,in(veto),false)],gt(next(left),0))]),D).
example(triangle,D) :-
    def(triangle,[frequency-q(0,4)],[gain-q(0,1)],[],[param(center,q(1,3),2)],
        tree([bind(d,q(-4,4),sub(in(frequency),par(center)))],[],
             [gain-clip(sub(q(1),choose(gt(ref(d),q(0)),ref(d),sub(q(0),ref(d)))),q(0),q(1))]),D).
example(resonator,D) :-
    T=q(-2,2),
    def(resonator,[drive-bool,mod-q(-1r4,1r4),reset-bool],[spike-bool,x-T],
        [slot(x,T,0,activity),slot(y,T,0,activity)],[param(damp,q(1r4,1r2),1r2)],
        tree([bind(k,q(1r4,3r4),add(q(1r2),in(mod))),
              bind(a,T,clip(add(sub(mul(par(damp),old(x)),mul(ref(k),old(y))),
                                choose(in(drive),q(1),q(0))),q(-2),q(2))),
              bind(b,T,clip(add(mul(ref(k),old(x)),mul(par(damp),old(y))),q(-2),q(2))),
              bind(fire,bool,and(negate(in(reset)),gt(ref(a),q(5r4)))),
              bind(z,bool,or(in(reset),ref(fire)))],
             [x-choose(ref(z),q(0),ref(a)),y-choose(ref(z),q(0),ref(b))],
             [spike-ref(fire),x-next(x)]),D).
example(learner,D) :-
    T=i(0,3),
    def(learner,[enable-bool,reward-bool],[before-T,'after'-T,full-bool],
        [slot(w,T,1,learning)],[param(step,i(1,2),1)],
        tree([],[w-choose(in(enable),clip(choose(in(reward),add(old(w),par(step)),
                        sub(old(w),par(step))),0,3),old(w))],
             [before-old(w),'after'-next(w),full-eq(next(w),3)]),D).

motif([t-instance(T,[charge-external(charge),reset-external(reset),veto-delay(l,full,false)]),
       r-instance(R,[drive-now(t,on),mod-external(mod),reset-external(reset)]),
       l-instance(L,[enable-external(enable),reward-now(r,spike)])]) :-
    example(timer,T),example(resonator,R),example(learner,L).

% Two additional views of the same timer. The graph shares the computed count.
timer_view(Form,component(id(timer,V),I,S,P,T,B,E)) :-
    example(timer,component(_,I,S,P,T,_,E)), timer_body(Form,B),
    memberchk(Form-V,[tree-4,graph-5]).
timer_body(tree,tree(
    [bind(delta,i(-1,3),choose(in(charge),par(rate),-1))],
    [left-choose(in(reset),0,choose(in(veto),old(left),
                 clip(add(old(left),ref(delta)),0,3)))],
    [on-and(negate(in(veto)),gt(next(left),0))])).
timer_body(graph,graph(
    [node(delta,i(-1,3),choose,[in(charge),par(rate),-1]),
     node(sum,i(-1,6),add,[old(left),ref(delta)]),
     node(sat,i(0,3),clip,[ref(sum),0,3]),
     node(held,i(0,3),choose,[in(veto),old(left),ref(sat)]),
     node(count,i(0,3),choose,[in(reset),0,ref(held)]),
     node(positive,bool,gt,[ref(count),0]),
     node(show,bool,choose,[in(veto),false,ref(positive)])],
    [left-ref(count)],[on-ref(show)])).
