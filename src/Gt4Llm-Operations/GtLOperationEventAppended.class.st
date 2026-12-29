"
I am announced by an operation environment each time one of its operations appended an event ({{gtClass:GtLOperationEvent}}), its started and end lines included: what a log or a status writer follows.

Subscribe through {{gtMethod:GtLOperationEnvironment>>#subscribe:}} (the subscriber, a block or an object that answers value:, gets me). I am announced in the process that appended the event, outside every lock of the operation and of the runner: the operation's process, or the submitter's for the started and refused lines. Each subscriber gets the events in their order, but there is no order among subscribers. I carry the operation and the event ({{gtMethod:GtLOperationEventAppended>>#event}}). A subscriber that fails is a problem of the environment ({{gtMethod:GtLOperationEnvironment>>#subscriberProblems}}): the others still get the event, and it never changes the run.
"
Class {
	#name : 'GtLOperationEventAppended',
	#superclass : 'GtLOperationChanged',
	#instVars : [
		'event'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'accessing' }
GtLOperationEventAppended >> event [
	^ event
]

{ #category : 'accessing' }
GtLOperationEventAppended >> event: anEvent [
	event := anEvent
]
