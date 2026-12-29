:- module(dcl,[admit/1,initial/2,component_advance/7,advance/8,lower/2,
               verify_mapping/2,identity/2,catalogue/1,network_step/6,network_initial/2]).
:- use_module(library(apply)).
:- use_module(library(lists)).
:- use_module(library(pairs)).

% No goal or arithmetic term from the source is dispatched to the host.
reject(Why) :- throw(error(dcl(Why),_)).
bounded(X) :-
    ground(X), acyclic_term(X),
    size(X,0,2048,_).
size(X,D,N,R) :-
    D=<64, N>0, M is N-1,
    ( compound(X) -> compound_name_arguments(X,_,Args), D1 is D+1,
      foldl(child(D1),Args,M,R)
    ; atom(X) -> atom_length(X,L), L=<64, R=M
    ; X==[] -> R=M
    ; exact(X), R=M ).
child(D,X,N,R) :- size(X,D,N,R).
exact(X) :- rational(X), abs(numerator(X))=<2147483647, denominator(X)=<2147483647.
kind(bool,bool).
kind(i(L,H),i) :- integer(L),integer(H),L=<H.
kind(q(L,H),q) :- exact(L),exact(H),L=<H.
value(bool,V) :- memberchk(V,[true,false]).
value(i(L,H),V) :- integer(V),V>=L,V=<H.
value(q(L,H),V) :- exact(V),V>=L,V=<H.
name_ok(X) :- atom(X), \+ memberchk(X,[true,false,null]),atom_length(X,N),between(1,48,N).
unique(Pairs) :- pairs_keys(Pairs,K), sort(K,S),same_length(K,S),maplist(name_ok,K).
small(L) :- is_list(L),length(L,N),N=<32.
port(port(K,T,U,scalar,tick,one),K-T) :- name_ok(U),kind(T,_).
slot(slot(K,T,V,S),K-T,K-V) :-
    kind(T,_),value(T,V),memberchk(S,[none,activity,behavioural,learning,structural]).
param(param(K,T,V),K-T,K-V) :- kind(T,_),value(T,V).
schema(component(id(F,V),io(I,O),S,P,Time,_,Effects),env(A,B,C,[],[]),D,Init,Params) :-
    name_ok(F), integer(V), V>0,
    (Time==sync(tick) -> true ; reject(time_model(Time))),
    (Effects==[] -> true ; reject(effects(Effects))),
    maplist(small,[I,O,S,P]),maplist(port,I,A),maplist(port,O,D),
    maplist(slot,S,B,Init),maplist(param,P,C,Params),maplist(unique,[A,B,C,D]).

admit(D) :- lower(D,_).
initial(D,S) :- admit(D),once(schema(D,_,_,S,_)).
identity(D,version(Id,I,S,P,T,K,E)) :-
    lower(D,mapping(_,K)),D=component(Id,I,S,P,T,_,E).
catalogue(Ds) :-
    small(Ds),maplist(identity,Ds,Vs),
    forall((member(A,Vs),member(B,Vs),arg(1,A,I),arg(1,B,I)),A==B).

% Keep the complete original and stable binding/target names beside the plan.
lower(D,M) :-
    ( bounded(D),schema(D,Env,Out,_,_),D=component(_,_,_,_,_,Src,_),
      translate(Src,K),bounded(K),check_plan(K,Env,Out)
    -> M=mapping(Src,K)
    ; reject(invalid_definition) ).
verify_mapping(D,M) :- lower(D,Expected), Expected==M.
translate(tree(B,U,O),plan(B,U,O)).
translate(rules(B,U,O),plan(B,A,C)) :-
    maplist(cascade,U,A),maplist(cascade,O,C).
translate(graph(N,U,O),plan(B,U,O)) :-
    maplist(node,N,B),maplist(endpoint,U),maplist(endpoint,O).
endpoint(_-X) :- (X=next(_) -> true ; leaf(X)).
node(node(K,T,Op,Edges),bind(K,T,E)) :-
    small(Edges),maplist(leaf,Edges),memberchk(Op,[add,sub,mul,divide,gt,eq,and,or,negate,choose,clip,to_q]),
    E=..[Op|Edges].
leaf(in(_)).
leaf(old(_)).
leaf(par(_)).
leaf(ref(_)).
leaf(q(_)).
leaf(X) :- integer(X);memberchk(X,[true,false]).
cascade(K-cases(R,F),K-E) :-
    small(R),maplist(priority,R,Ps),sort(Ps,S),same_length(S,Ps),
    sort(1,@>=,R,Sorted),foldr_cases(Sorted,F,E).
priority(when(P,_,_),P) :- integer(P).
foldr_cases([],E,E).
foldr_cases([when(_,G,V)|Rs],F,choose(G,V,E)) :- foldr_cases(Rs,F,E).

check_plan(plan(B,U,O),Env,Out) :-
    maplist(small,[B,U,O]),foldl(binding,B,Env,E),
    E=env(I,S,P,L,[]),targets(S,U,E),targets(Out,O,env(I,S,P,L,S)).
binding(bind(K,T,X),E,env(I,S,P,[K-T|L],[])) :-
    E=env(I,S,P,L,[]),name_ok(K), \+ memberchk(K-_,L),kind(T,A),type(X,E,A).
targets(S,A,E) :-
    unique(A),same_length(S,A),
    forall(member(K-T,S),(memberchk(K-X,A),kind(T,C),type(X,E,C))).
lookup(in(K),env(A,_,_,_,_),V) :- memberchk(K-V,A).
lookup(old(K),env(_,A,_,_,_),V) :- memberchk(K-V,A).
lookup(par(K),env(_,_,A,_,_),V) :- memberchk(K-V,A).
lookup(ref(K),env(_,_,_,A,_),V) :- memberchk(K-V,A).
lookup(next(K),env(_,_,_,_,A),V) :- memberchk(K-V,A).

type(X,E,T) :- once(infer(X,E,K)), T=K.
infer(X,_,i) :- integer(X).
infer(q(X),_,q) :- exact(X).
infer(X,_,bool) :- memberchk(X,[true,false]).
infer(X,E,T) :- lookup(X,E,D),kind(D,T).
infer(choose(G,A,B),E,T) :- type(G,E,bool),type(A,E,T),type(B,E,T).
infer(to_q(A),E,q) :- type(A,E,i).
infer(negate(A),E,bool) :- type(A,E,bool).
infer(clip(A,L,H),E,T) :- type(A,E,T),numeric(T),type(L,E,T),type(H,E,T).
infer(X,E,T) :-
    compound(X),compound_name_arguments(X,F,[A,B]),
    type(A,E,K),signature(F,K,T),type(B,E,K).
numeric(i).
numeric(q).
signature(and,bool,bool).
signature(or,bool,bool).
signature(eq,T,bool) :- member(T,[i,q,bool]).
signature(gt,T,bool) :- numeric(T).
signature(divide,q,q).
signature(F,T,T) :- memberchk(F,[add,sub,mul]),numeric(T).

component_advance(D,C,I,S,N,O,F) :- advance(kernel,D,C,I,S,N,O,F).
advance(Mode,D,C,I,S,N,O,F) :-
    lower(D,mapping(Src,K)),
    ( C==tick -> true ; reject(context) ),
    ( bounded(I),bounded(S),schema(D,env(A,B,_,_,_),Out,_,P),
      frame(A,I),frame(B,S),
      (Mode==kernel -> Program=K ; Mode==direct,Program=Src),
      execute(Program,env(I,S,P,[],[]),NS,OS),frame(B,NS),frame(Out,OS)
    -> N=NS,O=OS,F=[]
    ; reject(invalid_step) ).
frame(S,V) :-
    small(V),unique(V),same_length(S,V),
    forall(member(K-T,S),(memberchk(K-X,V),observed(X),value(T,X))).
observed(X) :- ( memberchk(X,[absent,unknown,expired]) -> reject(signal(X)) ; true ).

execute(Program,E,N,O) :-
    Program=..[Form,B,U,R],foldl(evaluate_binding,B,E,Ready),
    Ready=env(I,S,P,L,[]),maplist(assign(Form,Ready),U,N),
    maplist(assign(Form,env(I,S,P,L,N)),R,O).
evaluate_binding(B,E,env(I,S,P,[K-V|L],[])) :-
    E=env(I,S,P,L,[]),
    ( B=bind(K,T,X) -> eval(X,E,V)
    ; B=node(K,T,Op,Edges),maplist(edge(E),Edges,Values),operate(Op,Values,V) ),
    value(T,V).
edge(E,X,V) :- eval(X,E,V).
assign(rules,E,K-cases(R,F),K-V) :- !,
    sort(1,@>=,R,Sorted),
    ( member(when(_,G,X),Sorted),eval(G,E,true) -> eval(X,E,V) ; eval(F,E,V) ).
assign(_,E,K-X,K-V) :- eval(X,E,V).
eval(X,E,V) :-
    ( raw(X,E,Y) -> (number(Y),\+exact(Y) -> reject(growth) ; V=Y)
    ; reject(undefined_expression) ).
raw(X,_,X) :- integer(X),!.
raw(X,_,X) :- memberchk(X,[true,false]),!.
raw(q(X),_,X) :- !.
raw(X,E,V) :- lookup(X,E,V),!.
raw(choose(G,A,B),E,V) :- !,(eval(G,E,true) -> eval(A,E,V) ; eval(B,E,V)).
raw(X,E,V) :- compound_name_arguments(X,F,Args),maplist(edge(E),Args,Vs),operate(F,Vs,V).
operate(to_q,[A],A).
operate(add,[A,B],V) :- V is A+B.
operate(sub,[A,B],V) :- V is A-B.
operate(mul,[A,B],V) :- V is A*B.
operate(divide,[A,B],V) :- ( B=:=0 -> reject(zero_divisor) ; V is A rdiv B ).
operate(clip,[A,L,H],V) :- L=<H,V is min(H,max(L,A)).
operate(gt,[A,B],V) :- ( A>B -> V=true ; V=false ).
operate(eq,[A,B],V) :- ( A==B -> V=true ; V=false ).
operate(and,[A,B],V) :- ( A==true,B==true -> V=true ; V=false ).
operate(or,[A,B],V) :- ( A==false,B==false -> V=false ; V=true ).
operate(negate,[A],V) :- ( A==false -> V=true ; V=false ).
operate(choose,[G,A,B],V) :- (G==true -> V=A ; V=B).

% Instance order is the feedthrough schedule. Each sink owns its delay cell.
network_initial(Net,S) :- layout(Net,S,_).
layout(Net,S,X) :-
    ( bounded(Net),small(Net),Net\=[],unique(Net),
      pairs_values(Net,Defs),maplist(instance_def,Defs,Ds),catalogue(Ds),
      schedule(Net,Net,[],S,Keys),sort(Keys,X),
      forall(member(A,X),external_type(Net,A))
    -> true ; reject(topology) ).
instance_def(instance(D,_),D).
external_type(Net,A) :-
    findall(T-U,(member(_-instance(component(_,io(I,_),_,_,_,_,_),W),Net),
                 member(K-external(A),W),member(port(K,T,U,_,_,_),I)),Types),
    sort(Types,[_]).
schedule([],_,_,[],[]).
schedule([K-instance(D,W)|Rest],All,Seen,[K-cell(S,B)|States],X) :-
    initial(D,S), D=component(_,io(I,_),_,_,_,_,_),
    small(W),unique(W),same_length(W,I),
    forall(member(port(N,T,U,scalar,tick,one),I),
           (memberchk(N-Source,W),compatible(Source,All,Seen,T,U))),
    findall(N-V,member(N-delay(_,_,V),W),B),
    findall(A,member(_-external(A),W),Keys),
    schedule(Rest,All,[K|Seen],States,Tail),append(Keys,Tail,X).
compatible(external(A),_,_,_,_) :- name_ok(A).
compatible(previous(K,N),All,_,T,unit) :-
    memberchk(K-instance(component(_,_,S,_,_,_,_),_),All),memberchk(slot(N,T,_,_),S).
compatible(now(K,N),All,Seen,T,U) :- memberchk(K,Seen),out_port(All,K,N,T,U).
compatible(delay(K,N,V),All,_,T,U) :- out_port(All,K,N,T,U),value(T,V).
out_port(All,K,N,T,U) :-
    memberchk(K-instance(component(_,io(_,O),_,_,_,_,_),_),All),
    memberchk(port(N,T,U,scalar,tick,one),O).

network_step(Net,X,S,N,O,[]) :-
    layout(Net,Template,Keys),
    ( bounded(X),bounded(S),unique(X),pairs_keys(X,A),sort(A,Keys),
      maplist(cell_shape,Template,S),
      foldl(run_instance(X,S),Net,pair([],[]),pair(Rev,NS)),
      reverse(Rev,Outputs),maplist(commit(Outputs,NS),Net,New)
    -> N=New,O=Outputs ; reject(network_step) ).
cell_shape(K-cell(_,B),K-cell(S,C)) :-
    small(S),small(C),pairs_keys(B,Keys),pairs_keys(C,Keys).
run_instance(X,S,K-instance(D,W),pair(Os,Ss),pair([K-O|Os],[K-N|Ss])) :-
    memberchk(K-cell(Old,B),S),maplist(wire(X,S,Os,B),W,I),
    component_advance(D,tick,I,Old,N,O,[]).
wire(X,_,_,_,N-external(A),N-V) :- memberchk(A-V,X).
wire(_,S,_,_,N-previous(K,A),N-V) :- memberchk(K-cell(St,_),S),memberchk(A-V,St).
wire(_,_,O,_,N-now(K,A),N-V) :- memberchk(K-Os,O),memberchk(A-V,Os).
wire(_,_,_,B,N-delay(_,_,_),N-V) :- memberchk(N-V,B).
commit(O,S,K-instance(_,W),K-cell(St,B)) :-
    memberchk(K-St,S),
    findall(N-V,(member(N-delay(J,A,_),W),memberchk(J-Os,O),memberchk(A-V,Os)),B).
