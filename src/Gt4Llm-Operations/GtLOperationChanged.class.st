"
I am announced by an operation after each of its events and for its progress, so that live views can update.

Subscribe to an operation's announcer ({{gtMethod:GtLOperation>>#announcer}}); I carry the operation ({{gtMethod:GtLOperationChanged>>#operation}}). A subscriber that fails is a problem of the operation and never aborts its run.
"
Class {
	#name : 'GtLOperationChanged',
	#superclass : 'Announcement',
	#instVars : [
		'operation'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'accessing' }
GtLOperationChanged >> operation [
	^ operation
]

{ #category : 'accessing' }
GtLOperationChanged >> operation: anOperation [
	operation := anOperation
]
