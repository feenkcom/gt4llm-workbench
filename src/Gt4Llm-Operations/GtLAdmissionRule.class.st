"
I am one rule of the admission of operations: a name, the question I answer, the check that answers nil or why an operation may not run, and the client that added me (the core when nil).

My phase says when the runner asks me: #unlocked before its mutex, where slow facts may be read; #locked inside it, cheap and atomic with the admission; or #both, first before the mutex and again inside it. {{gtMethod:GtLAdmissionRule>>#refusalOf:}} gets the attempt ({{gtClass:GtLAdmissionAttempt}}) and answers nil or the reason. A rule that judges only some operations (the workbench's, only those of a work session) is not asked for the others, and an operation's Admission view says so ({{gtMethod:GtLAdmissionRule>>#judgingOnly:as:}}). The admission keeps the rules in their order ({{gtClass:GtLOperationAdmission}}). A rule that code refers to has its name on the class side of the admission or of its client ({{gtMethod:GtLOperationAdmission class>>#busyRuleName}}), so code compares a refusing rule with that name, never with a literal.
"
Class {
	#name : 'GtLAdmissionRule',
	#superclass : 'Object',
	#instVars : [
		'name',
		'question',
		'phase',
		'check',
		'client',
		'judged'
	],
	#category : 'Gt4Llm-Operations-Running',
	#package : 'Gt4Llm-Operations',
	#tag : 'Running'
}

{ #category : 'instance creation' }
GtLAdmissionRule class >> named: aName phase: aSymbol question: aString check: aBlock [
	"aSymbol is #unlocked (asked before the runner's mutex), #locked (in it) or #both; aBlock gets a GtLAdmissionAttempt and answers nil or why it is refused."

	^ self new
		setName: aName
		phase: aSymbol
		question: aString
		check: aBlock
]

{ #category : 'accessing' }
GtLAdmissionRule >> askedText [
	"When the runner asks me, as the views say it."

	phase = #locked ifTrue: [ ^ 'in the mutex' ].
	phase = #both ifTrue: [ ^ 'before and in the mutex' ].
	^ 'before the mutex'
]

{ #category : 'accessing' }
GtLAdmissionRule >> client [
	"The name of the client that added me (GtLOperationAdmission>>#addRules:ofClient:), nil for a rule of the core."

	^ client
]

{ #category : 'accessing' }
GtLAdmissionRule >> client: aName [
	client := aName
]

{ #category : 'accessing' }
GtLAdmissionRule >> fromText [
	^ client ifNil: [ 'core' ]
]

{ #category : 'views' }
GtLAdmissionRule >> gtOverviewFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Overview';
		priority: 10;
		question: 'What does this rule of the admission ask, when, and who added it?';
		items: [ {'Rule' -> name.
				'Question' -> question.
				'Asked' -> self askedText.
				'From' -> self fromText.
				'Check' -> check printString} ];
		column: 'Property'
			text: [ :each | each key ]
			width: 80;
		column: 'Value' text: [ :each | each value ]
]

{ #category : 'testing' }
GtLAdmissionRule >> isAskedLocked [
	^ phase ~= #unlocked
]

{ #category : 'testing' }
GtLAdmissionRule >> isAskedUnlocked [
	^ phase ~= #locked
]

{ #category : 'accessing' }
GtLAdmissionRule >> judges: anOperation [
	^ judged isNil or: [ judged key value: anOperation ]
]

{ #category : 'accessing' }
GtLAdmissionRule >> judgingOnly: aBlock as: aText [
	"I judge only the operations for which aBlock answers true, aText says which ones; the runner does not ask me for the others."

	judged := aBlock -> aText
]

{ #category : 'accessing' }
GtLAdmissionRule >> name [
	^ name
]

{ #category : 'accessing' }
GtLAdmissionRule >> notJudgedText [
	^ 'not asked: not ' , judged value
]

{ #category : 'printing' }
GtLAdmissionRule >> printOn: aStream [
	aStream
		nextPutAll: name;
		nextPutAll: ' (';
		nextPutAll: self askedText;
		nextPut: $)
]

{ #category : 'accessing' }
GtLAdmissionRule >> question [
	^ question
]

{ #category : 'judging' }
GtLAdmissionRule >> refusalOf: aSubmission [
	^ check value: aSubmission
]

{ #category : 'initialization' }
GtLAdmissionRule >> setName: aName phase: aSymbol question: aString check: aBlock [
	name := aName.
	phase := aSymbol.
	question := aString.
	check := aBlock
]
