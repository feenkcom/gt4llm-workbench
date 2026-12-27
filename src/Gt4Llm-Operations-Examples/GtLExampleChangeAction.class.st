"
I am an example action whose undo an example can make impossible.

I change nothing, and my undo is a {{gtClass:GtLExampleUndoChangeAction}} that is impossible while my blocker file exists.

{{gtMethod:GtLOperationExampleFixtures>>#failedChangeOf:on:}} builds with me an operation that failed with its undo pending, the starting point of the repair, undo and lease examples ({{gtClass:GtLOperationRepairExamples}}, {{gtClass:GtLOperationUndoExamples}}, {{gtClass:GtLOperationLeaseExamples}}).
"
Class {
	#name : 'GtLExampleChangeAction',
	#superclass : 'GtLAction',
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'declaring' }
GtLExampleChangeAction class >> jsonType [
	^ 'example.change'
]

{ #category : 'instance creation' }
GtLExampleChangeAction class >> name: aString blocker: aLocation [
	^ self with: (Dictionary new at: 'name' put: aString; at: 'blocker' put: aLocation; yourself)
]

{ #category : 'declaring' }
GtLExampleChangeAction class >> parameters [
	^ {GtLParameter named: #name kind: #string.
		GtLParameter named: #blocker kind: #location}
]

{ #category : 'running' }
GtLExampleChangeAction >> compensationIn: aStep [
	^ GtLExampleUndoChangeAction with: (Dictionary new at: 'name' put: (self at: #name); at: 'blocker' put: (self at: #blocker); yourself)
]

{ #category : 'accessing' }
GtLExampleChangeAction >> label [
	^ 'Change ' , (self at: #name)
]

{ #category : 'running' }
GtLExampleChangeAction >> performIn: aStep [
]
