"
I am the start or the end of an operation, or its refusal, as a Beacon signal.

The start and a refusal carry the plan's kind, target and digest, and the operation's label, cause and parent; every signal of mine carries the data of its event, never the plan, a record or an action ({{gtMethod:GtLBeaconEmitter>>#dataOf:in:}}). A client can give the operations of some kinds a subclass of mine, so that a log tells them apart ({{gtMethod:GtLBeaconEmitter>>#signalClass:forKinds:}}).
"
Class {
	#name : 'GtLOperationSignal',
	#superclass : 'GtLBeaconSignal',
	#category : 'Gt4Llm-Operations-Beacon-Signals',
	#package : 'Gt4Llm-Operations-Beacon',
	#tag : 'Signals'
}
