:- begin_tests(dcl).
:- use_module(dcl).
:- use_module(examples).
:- use_module(library(time)).

bit(true).
bit(false).
case_timer :-
    between(0,3,L),bit(C),bit(R),bit(V),
    ( R=true -> M=0 ; V=true -> M=L ; C=true -> M is min(L+2,3) ; M is max(L-1,0) ),
    ( V=false,M>0 -> O=true ; O=false ),
    example(timer,D),
    findall(N-Y,component_advance(D,tick,[charge-C,reset-R,veto-V],[left-L],N,Y,[]),Results),
    assertion(Results==[[left-M]-[on-O]]).
test(timer_all) :- findall(x,case_timer,X),length(X,32).
test(latch_all) :-
    example(latch,D),
    forall((bit(B),bit(S),bit(C)),
      ((C=false,(B=true;S=true) -> M=true ; M=false),
       component_advance(D,tick,[set-S,clear-C],[bit-B],[bit-M],[on-M],[]))).
test(frozen) :-
    example(learner,D),component_advance(D,tick,[enable-false,reward-true],
        [w-2],[w-2],[before-2,after-2,full-false],[]).
test(zero) :- example(threshold,D),component_advance(D,tick,[x-0],[],[],[on-false],[]).
test(unavailable,[forall(member(A,[absent,expired,unknown])),throws(error(dcl(signal(A)),_))]) :-
    example(threshold,D),component_advance(D,tick,[x-A],[],_,_,_).
test(bad_frame,[forall(member(X,[[],[x-false],[x-1.0],[x-5],[x-1,x-1],[y-1]])),
                throws(error(dcl(_),_))]) :-
    example(threshold,D),component_advance(D,tick,X,[],_,_,_).

body(B,component(id(test,1),io([],[port(o,bool,unit,scalar,tick,one)]),[],[],sync(tick),B,[])).
bad(tree([],[],[])).
bad(tree([],[],[o-true,o-false])).
bad(tree([],[],[o-choose(true,false,1)])).
bad(tree([],[],[o-call(halt)])).
bad(tree([],[],[o-eq(1,q(1))])).
bad(tree([bind(a,bool,ref(a))],[],[o-true])).
bad(tree([],[],[o-next(x)])).
bad(graph([node(k,bool,and,[ref(k),true])],[],[o-ref(k)])).
bad(rules([],[],[o-cases([when(1,true,true),when(1,false,false)],false)])).
bad(rules([],[],[o-cases([when(1,false,true)])])).
test(reject,[forall(bad(B)),throws(error(dcl(invalid_definition),_))]) :- body(B,D),admit(D).
test(zero_divisor,[throws(error(dcl(zero_divisor),_))]) :-
    body(tree([],[],[o-gt(divide(q(1),q(0)),q(0))]),D),component_advance(D,tick,[],[],_,_,_).
test(lazy) :-
    body(tree([],[],[o-choose(true,true,gt(divide(q(1),q(0)),q(0)))]),D),
    component_advance(D,tick,[],[],[],[o-true],[]).
test(growth,[forall(member(X,[add(2147483647,1),mul(q(1r65536),q(1r65536))])),
             throws(error(dcl(growth),_))]) :-
    body(tree([],[],[o-eq(X,X)]),D),component_advance(D,tick,[],[],_,_,_).
test(wrong_mapping,[fail]) :-
    threshold(graph,0,D),lower(D,mapping(S,_)),verify_mapping(D,mapping(S,plan([],[],[on-true]))).
test(conflicting_versions,[fail]) :-
    body(tree([],[],[o-true]),A),body(tree([],[],[o-false]),B),catalogue([A,B]).
test(extra_guard) :-
    body(rules([],[],[o-cases([when(1,true,true),when(2,true,false)],true)]),D),
    component_advance(D,tick,[],[],[],[o-false],[]).
test(oversize,[throws(error(dcl(_),_))]) :-
    length(L,40),maplist(=(o-true),L),body(tree([],[],L),D),admit(D).
test(unsupported,[forall(member(T-E,[event-[],sync(other)-[],sync(tick)-[write]])),throws(error(dcl(_),_))]) :-
    admit(component(id(foo,1),io([],[]),[],[],T,tree([],[],[]),E)).
test(cycle,[throws(error(dcl(topology),_))]) :-
    example(toggle,D),network_initial([a-instance(D,[pulse-now(a,on)])],_).
test(isolation) :-
    example(toggle,D),Net=[a-instance(D,[pulse-external(go)]),b-instance(D,[pulse-previous(a,bit)])],
    network_initial(Net,S),network_step(Net,[go-true],S,N,[a-[on-true],b-[on-false]],[]),
    network_step(Net,[go-false],N,_,[a-[on-true],b-[on-true]],[]).
test(delay) :-
    motif(M),network_initial(M,[A,B,l-cell(_,C)]),
    S=[A,B,l-cell([w-3],C)],X=[charge-true,reset-false,mod-0,enable-false],
    network_step(M,X,S,N,[t-[on-true]|_],[]),
    network_step(M,X,N,_,[t-[on-false]|_],[]).
test(timeout) :- catch((call_with_time_limit(0.01,sleep(1)),fail),E,
    (E==time_limit_exceeded -> true ; E=time_limit_exceeded(_))).
test(duplicate_update,[throws(error(dcl(invalid_definition),_))]) :-
    example(toggle,component(Id,I,S,P,T,_,E)),
    admit(component(Id,I,S,P,T,tree([],[bit-true,bit-false],[on-next(bit)]),E)).
test(bounds,[throws(error(dcl(invalid_step),_))]) :-
    example(learner,component(Id,I,S,P,T,tree(_,_,R),E)),
    component_advance(component(Id,I,S,P,T,tree([],[w-4],R),E),tick,
                      [enable-true,reward-true],[w-1],_,_,_).
test(wrong_units,[throws(error(dcl(topology),_))]) :-
    example(toggle,D),D=component(Id,io(_,O),S,P,T,B,E),
    D2=component(id(changed,1),io([port(pulse,bool,other,scalar,tick,one)],O),S,P,T,B,E),
    Id=id(toggle,1),network_initial([a-instance(D,[pulse-external(x)]),
                                    b-instance(D2,[pulse-now(a,on)])],_).
test(mixed_external,[throws(error(dcl(topology),_))]) :-
    example(toggle,D),example(threshold,F),
    network_initial([a-instance(D,[pulse-external(x)]),b-instance(F,[x-external(x)])],_).
test(no_implicit_cast,[throws(error(dcl(invalid_definition),_))]) :-
    body(tree([],[],[o-gt(add(1,q(2)),q(0))]),D),admit(D).
test(explicit_conversion) :-
    body(tree([],[],[o-eq(to_q(add(2,3)),q(5))]),D),
    component_advance(D,tick,[],[],[],[o-true],[]).
test(resonance_trace) :-
    example(resonator,D),
    component_advance(D,tick,[drive-true,mod-0,reset-false],[x-0,y-0],A,[spike-false,x-1],[]),
    component_advance(D,tick,[drive-false,mod-0,reset-false],A,[x-1r2,y-1r2],_,[]),
    component_advance(D,tick,[drive-true,mod-0,reset-false],A,[x-0,y-0],[spike-true,x-0],[]).
:- end_tests(dcl).
