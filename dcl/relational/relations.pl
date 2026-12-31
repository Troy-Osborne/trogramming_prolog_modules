:- module(relations,[relation_lower/3,network_lower/3]).
:- use_module('../dcl').
:- use_module(library(pairs)).

% Relations own a single binding, update or readout. Expressions retain every
% dependency, and the kernel checks phases, terminal types and slot ownership.
relation_lower(profile(Id,IO,S,P,Rs),Definition,witness(Rs,Mapping)) :-
    dcl:bounded(Rs), dcl:small(Rs),
    maplist(relation_id,Rs,Ids),sort(Ids,Unique),same_length(Ids,Unique),
    maplist(classify,Rs,Terms),
    findall(B,member(bind-B,Terms),Bs),
    findall(U,member(update-U,Terms),Us),
    findall(O,member(read-O,Terms),Os),
    Definition=component(Id,IO,S,P,sync(tick),tree(Bs,Us,Os),[]),
    lower(Definition,Mapping),verify_mapping(Definition,Mapping).
relation_id(rel(Id,_,_,_,_),Id) :- dcl:name_ok(Id).
classify(rel(_,Role,derive,derived(K,T),Expr),bind-bind(K,T,Expr)) :-
    memberchk(Role,[accumulate,modulate,propagate]).
classify(rel(_,Role,commit,slot(K),Expr),update-(K-Expr)) :-
    memberchk(Role,[accumulate,modulate,reset,terminate,mode]).
classify(rel(_,Role,readout,out(K),Expr),read-(K-Expr)) :-
    memberchk(Role,[propagate,veto,observe]).

network_lower(Source,Net,witness(Source,Net)) :-
    dcl:bounded(Source),dcl:small(Source),
    findall(Id,(member(_-instance(_,Links),Source),member(link(Id,_,_),Links)),Ids),
    sort(Ids,Unique),same_length(Ids,Unique),
    maplist(instance,Source,Net),network_initial(Net,_).
instance(K-instance(D,Links),K-instance(D,Wires)) :- maplist(link,Links,Wires).
link(link(Id,Port,Source),Port-Source) :- dcl:name_ok(Id).
