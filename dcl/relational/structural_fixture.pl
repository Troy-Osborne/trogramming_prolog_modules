% Data-only development fixture. No new kernel syntax, opcodes or scheduler.
:- module(structural_fixture,[instantiate/3,probe/3]).
:- use_module(relations).
:- use_module('../dcl').

pair([I,J]) :- integer(I),integer(J),between(0,5,I),between(0,5,J),I<J.
key(P,I,K) :- atom_concat(P,I,K).
port(I,port(K,bool,unit,scalar,tick,one)) :- key(x,I,K).
op(xor,X,Y,negate(eq(X,Y))).
op(and,X,Y,and(X,Y)).
op(or,X,Y,or(X,Y)).
edge(F,I,[U,V],rel(K,propagate,derive,derived(K,bool),E)) :-
    key(e,I,K),key(x,U,A),key(x,V,B),op(F,in(A),in(B),E).
indicator(G,A,I,choose(E,1,0)) :-
    key(e,I,K),op(G,ref(K),ref(A),E).
sum_term(X,Y,add(X,Y)).
instantiate(S,D,W) :-
    dcl:bounded(S),S=shape(Pairs,F,Index,G,K),
    length(Pairs,6),maplist(pair,Pairs),sort(Pairs,Unique),length(Unique,6),
    integer(Index),between(0,5,Index),integer(K),between(1,5,K),
    numlist(0,5,Is),maplist(port,Is,Inputs),maplist(edge(F),Is,Pairs,Edges),
    select(Index,Is,Rest),key(e,Index,A),maplist(indicator(G,A),Rest,Terms),
    foldl(sum_term,Terms,0,Sum),Limit is K-1,
    Out=rel(result,observe,readout,out(y),gt(Sum,Limit)),append(Edges,[Out],Rs),
    IO=io(Inputs,[port(y,bool,unit,scalar,tick,one)]),
    % One isolated catalogue per fixture. Identity includes the full mapping.
    relation_lower(profile(id(probe,1),IO,[],[],Rs),D,W).
bit(X,I,K-B) :- key(x,I,K),(X /\ (1<<I) =:= 0 -> B=false ; B=true).
probe(D,X,V) :-
    between(0,63,X),numlist(0,5,Is),maplist(bit(X),Is,Frame),
    advance(direct,D,tick,Frame,[],[],[y-B],[]),
    advance(kernel,D,tick,Frame,[],[],[y-B],[]),
    (B==true -> V=1 ; V=0).
