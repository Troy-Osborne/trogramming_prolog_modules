:- module(bridge,[export/0,replay/0,emit/2]).
:- use_module(dcl).
:- use_module(examples).
:- use_module(library(http/json)).
:- use_module(library(apply)).
:- use_module(library(pairs)).

% Data-only interchange. Non-integral rationals travel as [numerator,denominator].
encode(X,Y) :-
    ( is_list(X) -> maplist(encode,X,Y)
    ; compound(X) -> compound_name_arguments(X,F,Args),maplist(encode,Args,A),Y=[F|A]
    ; rational(X),\+integer(X) -> N is numerator(X),D is denominator(X),Y=[N,D]
    ; Y=X ).
emit(D,Record) :-
    lower(D,M),verify_mapping(D,M),D=component(Id,IO,S,P,_,_,_),
    encode(spec(Id,IO,S,P,M),Record).
spec(K,D) :- example(K,D).
% A non-neural conversion fixture. No changes to compiler or interpreter.
spec(mean,component(id(mean,1),
    io([port(x,i(-3,3),unit,scalar,tick,one),port(y,i(-3,3),unit,scalar,tick,one)],
       [port(mean,q(-3,3),unit,scalar,tick,one)]),[],[],sync(tick),
    tree([],[],[mean-divide(to_q(add(in(x),in(y))),q(2))]),[])).
spec(threshold_graph,D) :- threshold(graph,0,D).
spec(threshold_rules,D) :- threshold(rules,0,D).
spec(timer_graph,D) :- timer_view(graph,D).
spec(timer_tree,D) :- timer_view(tree,D).
spec(timer_slow,D) :- variant(timer,1,D).
spec(timer_fast,D) :- variant(timer,3,D).
spec(learner_fast,D) :- variant(learner,2,D).
spec(resonator_low,D) :- variant(resonator,1r4,D).
spec(triangle_low,D) :- variant(triangle,1,D).
spec(hysteresis_low,D) :-
    example(hysteresis,component(_,I,S,[param(K,T,_),H],C,B,E)),
    D=component(id(hysteresis,2),I,S,[param(K,T,-2),H],C,B,E).
spec(threshold_low,D) :- threshold(tree,-1,D).
variant(K,V,component(id(K,Version),I,S,[param(A,T,V)],C,B,E)) :-
    example(K,component(_,I,S,[param(A,T,_)],C,B,E)),
    ( V==3 -> Version=3 ; Version=2 ).
export :-
    findall(K-D,spec(K,D),Sources),pairs_values(Sources,Ds),catalogue(Ds),
    maplist(record,Sources,Pairs),dict_create(Defs,defs,Pairs),
    motif(M),network_initial(M,_),
    findall([K,F,W],(member(K-instance(D,Links),M),example(F,D),encode(Links,W)),Net),
    json_write_dict(current_output,_{defs:Defs,net:Net},[width(0)]).

record(K-D,K-R) :- emit(D,R).

decode([N,D],V) :- !,integer(N),integer(D),D>0,V is N rdiv D.
decode(V,V) :- integer(V);memberchk(V,[true,false]).
pair_value(K-X,K-V) :- decode(X,V).
frame(D,P) :- dict_pairs(D,_,X),maplist(pair_value,X,P).
encoded(K-V,K-Y) :- encode(V,Y).
result(P,D) :- maplist(encoded,P,X),dict_create(D,r,X).
step(D,Mode,Input,State,Next,[N,O]) :-
    frame(Input,I),advance(Mode,D,tick,I,State,Next,Outputs,[]),
    result(Next,N),result(Outputs,O).
net_result(K-P,K-D) :- result(P,D).
net_store(K-cell(S,B),K-[A,C]) :- result(S,A),result(B,C).
net_step(M,Input,S,T,[N,O]) :-
    frame(Input,I),network_step(M,I,S,T,Y,[]),
    maplist(net_store,T,A),dict_create(N,r,A),maplist(net_result,Y,B),dict_create(O,r,B).
trace(C,Y) :-
    K=C.key,X=C.inputs,length(X,L),between(1,32,L),
    ( K==motif -> motif(M),network_initial(M,S),chain(net_step(M),X,S,Y)
    ; spec(K,D),frame(C.state,S),
      chain(step(D,direct),X,S,Y),chain(step(D,kernel),X,S,Z),Y==Z ).
chain(_,[],_,[]).
chain(P,[X|Xs],S,[Y|Ys]) :- call(P,X,S,T,Y),chain(P,Xs,T,Ys).
replay :-
    json_read_dict(current_input,Cases,[value_string_as(atom)]),
    length(Cases,N),N=<512,maplist(trace,Cases,Traces),
    json_write_dict(current_output,Traces,[width(0)]).
