"
I am what one step of a plan does, as data: a stable type and declared parameters, never live objects or blocks.

Because I am data, a plan can be shown before it runs, journaled, read back after a restart and checked. A step asks me three things, in this order:
- {{gtMethod:GtLAction>>#checkIn:}}, on a read-only host: is the change there already (satisfied: the step is skipped), needed, or impossible (the step fails without acting); the answer is a {{gtClass:GtLCheckResult}};
- {{gtMethod:GtLAction>>#undoActionIn:}}, on a read-only host and before the change: the action that undoes it, or nil; it is journaled before the change, so an interrupted run still knows its undo;
- {{gtMethod:GtLAction>>#performIn:}}: the change, through the step ({{gtClass:GtLStepContext}}: the host, waits, owned processes, outputs).

A subclass declares on its class side its type ({{gtMethod:GtLTypedRecord class>>#jsonType}}) and its parameters ({{gtMethod:GtLAction class>>#parameters}}, each a {{gtClass:GtLActionParameter}}); its record, reading back, equality and Record view come from me. A parameter may name the output of an earlier step of the same plan ({{gtClass:GtLOutputReference}}). An action that needs a capability of the host declares its intent ({{gtMethod:GtLAction class>>#hostIntent}}), so a host that has not built it refuses the plan. Without a check of my own the step always acts; an action that is an undo has a check of its own, so an undo whose run was cut runs again only when needed.

I am a typed record of the role action ({{gtClass:GtLTypedRecord}}): an unknown type or a newer type version reads back as a {{gtClass:GtLUnresolvedAction}}, whose check is impossible, so it never runs.
"
Class {
	#name : 'GtLAction',
	#superclass : 'GtLTypedRecord',
	#instVars : [
		'values'
	],
	#category : 'Gt4Llm-Operations-Records',
	#package : 'Gt4Llm-Operations',
	#tag : 'Records'
}

{ #category : 'reading' }
GtLAction class >> fromRecord: aDictionary [
	^ self fromRecord: aDictionary role: #action
]

{ #category : 'reading' }
GtLAction class >> fromRecord: aDictionary role: aRole [
	"An action is read by its type only: a record that names a class without a type stays unresolved"

	| aRecord |
	(aDictionary at: 'type' ifAbsent: [ nil ]) isString
		ifFalse: [ ^ GtLUnresolvedAction record: aDictionary ].
	aRecord := [ GtLRecordTypes new recordFrom: aDictionary role: aRole ]
			on: Error
			do: [ :anError | anError return: nil ].
	^ (aRecord isKindOf: GtLAction)
		ifTrue: [ aRecord ]
		ifFalse: [ GtLUnresolvedAction record: aDictionary ]
]

{ #category : 'declaring' }
GtLAction class >> hostIntent [
	"The intent of the host I need (GtLHost class>>#intents), or nil when I need none: a host that has not built it refuses a plan that holds me (GtLPlan>>#add:)."

	^ nil
]

{ #category : 'testing' }
GtLAction class >> isAbstract [
	^ self == GtLAction
]

{ #category : 'declaring' }
GtLAction class >> isFatal [
	"For startup actions: whether a failure stops the image. An unresolved record is fatal."

	^ true
]

{ #category : 'declaring' }
GtLAction class >> jsonRole [
	^ #action
]

{ #category : 'declaring' }
GtLAction class >> outputs [
	"The keys of the outputs my perform gives (GtLStepContext>>#output:put:), so a planner can point a later step of the same plan at them with a GtLOutputReference."

	^ #()
]

{ #category : 'declaring' }
GtLAction class >> parameters [
	^ #()
]

{ #category : 'reading' }
GtLAction class >> unresolvedRecord: anUnresolvedRecord [
	"An action that no class reads is still an action, which a plan holds and whose check is impossible."

	^ GtLUnresolvedAction unresolved: anUnresolvedRecord
]

{ #category : 'instance creation' }
GtLAction class >> with: aDictionary [
	| anAction |
	anAction := self new.
	aDictionary keysAndValuesDo: [ :aKey :aValue | anAction at: aKey put: aValue ].
	^ anAction
]

{ #category : 'comparing' }
GtLAction >> = anObject [
	^ self class = anObject class and: [ self recordLine = anObject recordLine ]
]

{ #category : 'converting' }
GtLAction >> asRecord [
	^ GtLCanonicalJson canonical: self asSpecDictionary
]

{ #category : 'accessing' }
GtLAction >> at: aName [
	^ self values at: aName asString ifAbsent: [ nil ]
]

{ #category : 'accessing' }
GtLAction >> at: aName put: aValue [
	(self class parameters anySatisfy: [ :each | each name = aName asString ])
		ifFalse: [ ^ self error: self class jsonType , ' declares no parameter ' , aName ].
	^ self values at: aName asString put: aValue
]

{ #category : 'running' }
GtLAction >> checkIn: aContext [
	"Conservative: without a reviewed reason, a step always acts."

	^ GtLCheckResult needed: 'no check: the step always acts'
]

{ #category : 'views' }
GtLAction >> gtRecordFor: aView [
	<gtView>
	^ aView textEditor
		title: 'Record';
		question: 'What does the plan record of this action hold, as the journal keeps it?';
		priority: 20;
		text: [ GtLCanonicalJson textOf: self asRecord ]
]

{ #category : 'testing' }
GtLAction >> hasCheck [
	"Whether my class has a check of its own, which can tell whether my step would act now (GtLStepRun>>#checkNow): the default check always answers needed."

	^ (self class lookupSelector: #checkIn:) methodClass ~~ GtLAction
]

{ #category : 'comparing' }
GtLAction >> hash [
	^ self recordLine hash
]

{ #category : 'accessing' }
GtLAction >> heldTextAt: aKey [
	"What a plan shown says I hold as my parameter aKey: a text as it is, any other value as JSON."

	| aValue |
	aValue := self values at: aKey ifAbsent: [ nil ].
	aValue isString ifTrue: [ ^ aValue ].
	(aValue respondsTo: #asRecord) ifTrue: [ ^ aValue printString ].
	^ [ GtLCanonicalJson lineOf: aValue ]
		on: Error
		do: [ :anError | anError return: aValue printString ]
]

{ #category : 'declaring' }
GtLAction >> hostIntent [
	"The intent of the host my step needs (GtLHost class>>#intents), or nil: my class's (hostIntent), unless my parameters say which (an action shared by several run modes)."

	^ self class hostIntent
]

{ #category : 'accessing' }
GtLAction >> intent [
	^ ''
]

{ #category : 'accessing' }
GtLAction >> isFatal [
	^ self class isFatal
]

{ #category : 'accessing' }
GtLAction >> key [
	"Names what this action does, for markers: the same action of another operation (Plan again, Undo) recognises its own work."

	^ GtLCanonicalJson digestOf: self asRecord
]

{ #category : 'accessing' }
GtLAction >> label [
	^ self class jsonType
]

{ #category : 'checking' }
GtLAction >> neverPossibleReasonIn: aContext [
	"Why I, as an undo, can never run again, or nil (GtLUndoPlanner>>#impossibleUndoOf:). An undo that may become possible answers nil, and its check says impossible when it runs."

	^ nil
]

{ #category : 'running' }
GtLAction >> performIn: aContext [
	^ self subclassResponsibility
]

{ #category : 'accessing' }
GtLAction >> progressTextOf: aStepRun [
	"What a step of mine shows in the Progress column of its operation's Steps view."

	^ ''
]

{ #category : 'converting' }
GtLAction >> readSpecParameters: aDictionary [
	"A missing key reads the parameter's default."

	self class parameters
		do: [ :each |
			self
				at: each name
				put: (aDictionary
						at: each name
						ifPresent: [ :aValue | each read: aValue ]
						ifAbsent: [ each defaultValue ]) ]
]

{ #category : 'converting' }
GtLAction >> recordLine [
	^ GtLCanonicalJson lineOf: self asRecord
]

{ #category : 'accessing' }
GtLAction >> referencedSteps [
	"The indexes of the steps whose outputs my parameters read."

	^ (self values values select: [ :each | each isKindOf: GtLOutputReference ])
		collect: [ :each | each stepIndex ]
]

{ #category : 'running' }
GtLAction >> refusalOn: aHost [
	"Why aHost cannot run me, or nil: my host intent, when aHost has not built it (GtLHost>>#refusalFor:)."

	^ self hostIntent ifNotNil: [ :anIntent | aHost refusalFor: anIntent ]
]

{ #category : 'accessing' }
GtLAction >> skippedReasonFrom: aCheckReason [
	"The outcome of an operation whose commit point, an instance of me, was skipped because its check found it done already: by default the check's reason."

	^ aCheckReason
]

{ #category : 'testing' }
GtLAction >> stopsProcessTree [
	"Whether I stop a process and its children (the undo of an owned process): a pending one of mine whose process still runs means an operation still owns that process."

	^ false
]

{ #category : 'running' }
GtLAction >> undoActionIn: aContext [
	^ nil
]

{ #category : 'running' }
GtLAction >> valueOf: aName in: aContext [
	"A parameter's value; a reference to an earlier output (GtLOutputReference) is resolved in aContext."

	| aValue |
	aValue := self at: aName.
	^ (aValue isKindOf: GtLOutputReference)
		ifTrue: [ aContext outputOf: aValue ]
		ifFalse: [ aValue ]
]

{ #category : 'accessing' }
GtLAction >> values [
	^ values ifNil: [ values := Dictionary new ]
]

{ #category : 'converting' }
GtLAction >> writeSpecParametersTo: aDictionary [
	self class parameters
		do: [ :each | (self at: each name) ifNotNil: [ :aValue | aDictionary at: each name put: (each write: aValue) ] ]
]
