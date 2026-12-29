"
I am a change of the workbench's lease in its Beacon log: taken (with the holder it was taken from), held by another workbench image, released or withdrawn.

Taking the lease is not an operation, so it has a signal of its own ({{gtClass:GtLWorkbenchLease}} emits me). I am a normal-operation signal ({{gtMethod:GtLLeaseSignal class>>#gtNormalOperationSignal}}): a log that leaves those out leaves me out.
"
Class {
	#name : 'GtLLeaseSignal',
	#superclass : 'GtLBeaconSignal',
	#category : 'Gt4Llm-Workbench-Beacon',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Beacon'
}

{ #category : 'testing' }
GtLLeaseSignal class >> gtNormalOperationSignal [
	^ true
]
