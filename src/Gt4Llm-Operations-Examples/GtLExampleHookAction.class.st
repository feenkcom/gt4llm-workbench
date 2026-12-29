"
I am an example action that runs a named block and counts my runs.

So an example can act at the moment a step or an undo runs, and tell how often it ran.

{{gtMethod:GtLExampleHookAction class>>#hook:do:}} sets the block of a name (and resets its count), {{gtMethod:GtLExampleHookAction class>>#hook:undo:}} makes an action of that hook whose undo is the action of another hook (or none), and {{gtMethod:GtLExampleHookAction class>>#countOf:}} answers how often a hook ran. An undo that is a hook cannot check whether it ran, which some undo examples need.

{{gtClass:GtLOperationJournalExamples}}, {{gtClass:GtLOperationLeaseExamples}}, {{gtClass:GtLOperationUndoExamples}} and the examples of the packages built on the core use me, through {{gtMethod:GtLOperationExampleFixtures>>#hook:undo:}}.
"
Class {
	#name : 'GtLExampleHookAction',
	#superclass : 'GtLAction',
	#classVars : [
		'Counts',
		'Hooks'
	],
	#category : 'Gt4Llm-Operations-Examples-Support',
	#package : 'Gt4Llm-Operations-Examples',
	#tag : 'Support'
}

{ #category : 'counting' }
GtLExampleHookAction class >> countOf: aName [
	^ self counts at: aName ifAbsent: [ 0 ]
]

{ #category : 'counting' }
GtLExampleHookAction class >> counts [
	^ Counts ifNil: [ Counts := Dictionary new ]
]

{ #category : 'hooks' }
GtLExampleHookAction class >> hook: aName do: aBlock [
	self hooks at: aName put: aBlock.
	self counts removeKey: aName ifAbsent: [  ]
]

{ #category : 'instance creation' }
GtLExampleHookAction class >> hook: aName undo: anUndoName [
	^ self
		with: (Dictionary new
				at: 'hook' put: aName;
				at: 'undoHook' put: anUndoName;
				yourself)
]

{ #category : 'hooks' }
GtLExampleHookAction class >> hooks [
	^ Hooks ifNil: [ Hooks := Dictionary new ]
]

{ #category : 'declaring' }
GtLExampleHookAction class >> jsonType [
	^ 'example.hook'
]

{ #category : 'declaring' }
GtLExampleHookAction class >> parameters [
	^ {GtLActionParameter named: #hook kind: #string.
		(GtLActionParameter named: #undoHook kind: #string) default: nil}
]

{ #category : 'accessing' }
GtLExampleHookAction >> label [
	^ 'Hook ' , (self at: #hook)
]

{ #category : 'running' }
GtLExampleHookAction >> performIn: aContext [
	| aName |
	aName := self at: #hook.
	self class counts at: aName put: (self class countOf: aName) + 1.
	(self class hooks at: aName ifAbsent: [ nil ])
		ifNotNil: [ :aBlock | aBlock value: aContext ]
]

{ #category : 'running' }
GtLExampleHookAction >> undoActionIn: aContext [
	^ (self at: #undoHook) ifNotNil: [ :aName | self class hook: aName undo: nil ]
]
