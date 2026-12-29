"
I am the clock of a workbench: the current time its operations, journal lines and records are stamped with.

The workbench system holds me ({{gtClass:GtLWorkbenchSystem}}), so examples put a fake clock in my place. Waits do not use me: they use the environment's poller and real time.
"
Class {
	#name : 'GtLWorkbenchClock',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'accessing' }
GtLWorkbenchClock >> now [
	^ DateAndTime now
]
