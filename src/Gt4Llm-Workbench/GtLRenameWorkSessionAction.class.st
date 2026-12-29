"
I am the step that changes the title of a work session and writes it into its descriptor.

My check is satisfied when the work session has my new title already, needed when it has my old one, and impossible when it has neither: another rename came between. My undo is the same action with the titles swapped. The monitor marks the image's worlds again with the new title. {{gtClass:GtLRenameWorkSessionPlanner}} adds me.
"
Class {
	#name : 'GtLRenameWorkSessionAction',
	#superclass : 'GtLWorkSessionAction',
	#category : 'Gt4Llm-Workbench-Operations',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Operations'
}

{ #category : 'instance creation' }
GtLRenameWorkSessionAction class >> from: anOldTitle to: aNewTitle [
	^ self
		with: (Dictionary new
				at: 'from' put: anOldTitle;
				at: 'to' put: aNewTitle;
				yourself)
]

{ #category : 'declaring' }
GtLRenameWorkSessionAction class >> jsonType [
	^ 'session.rename'
]

{ #category : 'declaring' }
GtLRenameWorkSessionAction class >> parameters [
	^ {GtLActionParameter named: #from kind: #json.
		GtLActionParameter named: #to kind: #json}
]

{ #category : 'running' }
GtLRenameWorkSessionAction >> checkIn: aContext [
	| aTitle |
	aTitle := (self workSessionIn: aContext) userTitle.
	aTitle = (self at: #to)
		ifTrue: [ ^ GtLCheckResult satisfied: 'the title is ' , aTitle printString , ' already' ].
	aTitle = (self at: #from)
		ifTrue: [ ^ GtLCheckResult needed: 'the title is ' , aTitle printString ].
	^ GtLCheckResult
		impossible: 'the title is ' , aTitle printString , ', not ' , (self at: #from) printString
				, ': another rename came between'
]

{ #category : 'accessing' }
GtLRenameWorkSessionAction >> intent [
	^ 'writes the title the user gave into session.json'
]

{ #category : 'accessing' }
GtLRenameWorkSessionAction >> label [
	^ (self at: #to)
		ifNil: [ 'Clear the title' ]
		ifNotNil: [ :aTitle | 'Rename to ' , aTitle printString ]
]

{ #category : 'running' }
GtLRenameWorkSessionAction >> performIn: aContext [
	(self workSessionIn: aContext) writeTitle: (self at: #to)
]

{ #category : 'running' }
GtLRenameWorkSessionAction >> undoActionIn: aContext [
	^ self class from: (self at: #to) to: (self at: #from)
]
