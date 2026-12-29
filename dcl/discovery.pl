:- module(discovery,[tables/0]).
:- use_module(library(http/json)).
:- use_module(library(apply)).
:- use_module(library(lists)).
:- use_module(dcl).
:- use_module(bridge).
:- use_module(examples).

% Each line is an independent topology. No change to local transition laws.
wires(timer,[t-[charge-external(charge),reset-external(reset),veto-external(veto)]]).
wires(latch,[l-[set-external(set),clear-external(clear)]]).
wires(relay,[t-[charge-external(charge),reset-external(reset),veto-external(veto)],
             l-[set-delay(t,on,false),clear-external(clear)]]).
wires(loop,[t-[charge-external(charge),reset-external(reset),veto-delay(l,on,false)],
            l-[set-delay(t,on,false),clear-external(clear)]]).
wires(ordered,[t-[charge-external(charge),reset-external(reset),veto-delay(l,on,false)],
               l-[set-now(t,on),clear-external(clear)]]).

instantiate(V,t-W,t-instance(D,W)) :- bridge:spec(V,D).
instantiate(_,l-W,l-instance(D,W)) :- example(latch,D).

% Lossless finite coordinates, including every buffer, even redundant feedback.
vector([t-cell([left-N],[])],[N]).
vector([l-cell([bit-B],[])],[B]).
vector([t-cell([left-N],[]),l-cell([bit-B],[set-M])],[N,B,M]).
vector([t-cell([left-N],[veto-F]),l-cell([bit-B],[set-M])],[N,B,M,F]).
vector([t-cell([left-N],[veto-F]),l-cell([bit-B],[])],[N,B,F]).
output(_-[on-Y],Y).
bit(K,K-X) :- member(X,[false,true]).
transition(Net,S,I,edge(T,Y)) :-
    network_step(Net,I,S,T,O,[]),maplist(output,O,Y).

% Expand each reachable state exactly once, in first-discovery order.
expand([],_,_,Seen,Seen,[]).
expand([S|Queue],Net,Inputs,Seen,States,[Row|Rows]) :-
    maplist(transition(Net,S),Inputs,Row),
    findall(T,(member(edge(T,_),Row),\+memberchk(T,Seen)),Candidates),
    list_to_set(Candidates,New),append(Seen,New,Next),length(Next,N),N=<32,
    append(Queue,New,Tail),expand(Tail,Net,Inputs,Next,States,Rows).
index(States,edge(T,Y),[J,Y]) :- nth0(J,States,T).
indices(States,Edges,Row) :- maplist(index(States),Edges,Row).
table(C,V,Table) :-
    wires(C.name,W),maplist(instantiate(V),W,Net),network_initial(Net,S),
    length(C.inputs,L),between(1,4,L),
    findall(I,maplist(bit,C.inputs,I),Inputs),
    expand([S],Net,Inputs,[S],States,Raw),
    maplist(vector,States,Coordinates),maplist(indices(States),Raw,Edges),
    bridge:encode(W,Links),
    Table=_{model:C.name,version:V,states:Coordinates,edges:Edges,links:Links}.
tables :-
    json_read_dict(current_input,Spec,[value_string_as(atom)]),
    length(Spec.models,5),length(Spec.timer_versions,3),
    findall(T,(member(C,Spec.models),
               (C.name==latch -> V=latch ; member(V,Spec.timer_versions)),
               once(table(C,V,T))),Tables),
    length(Tables,13),json_write_dict(current_output,Tables,[width(0)]).
