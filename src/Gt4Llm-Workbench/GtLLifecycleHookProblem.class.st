"
I am the problem of one lifecycle hook, or pre-copy hook, of a work session that adds nothing at one of its entries.

My entry says where: #unreadable when the hook's record does not read back (its client class is not loaded), a point of {{gtMethod:GtLLifecycleHook class>>#points}} when its actionsAt:for: signals there, #imageArguments for its imageArgumentsFor: and #prompt for its promptFor:given:. The work session collects these problems ({{gtMethod:GtLWorkSession>>#lifecycleHookProblems}}) and lists my {{gtMethod:GtLLifecycleHookProblem>>#text}} among the problems of its row; the operation goes on without the hook's part.

A plan's basis keeps only {{gtMethod:GtLLifecycleHookProblem>>#asFact}}, the hook's type and the entry, not the error's text, so a hook that fails with another message each time does not make a plan shown stale.
"
Class {
	#name : 'GtLLifecycleHookProblem',
	#superclass : 'Object',
	#instVars : [
		'hookType',
		'role',
		'entry',
		'message'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLLifecycleHookProblem class >> hook: aHook entry: anEntry message: aString [
	^ self new
		setHookType: aHook jsonType asString
		role: aHook class jsonRole
		entry: anEntry
		message: aString
]

{ #category : 'instance creation' }
GtLLifecycleHookProblem class >> of: aHook at: anEntry asking: aBlock [
	"The problem when aBlock, which asks aHook at anEntry, signals; nil when it answers."

	^ [ aBlock value.
	nil ]
		on: Error
		do: [ :anError | 
			anError
				return: (self
						hook: aHook
						entry: anEntry
						message: anError messageText asString) ]
]

{ #category : 'instance creation' }
GtLLifecycleHookProblem class >> unreadable: anUnresolvedRecord [
	^ self new
		setHookType: anUnresolvedRecord recordName asString
		role: anUnresolvedRecord role
		entry: #unreadable
		message: anUnresolvedRecord problem asString
]

{ #category : 'converting' }
GtLLifecycleHookProblem >> asFact [
	"What a plan's basis keeps of me: the hook and where it adds nothing, not the error's text."

	^ Dictionary new
		at: 'hook' put: hookType;
		at: 'entry' put: entry asString;
		yourself
]

{ #category : 'accessing' }
GtLLifecycleHookProblem >> entry [
	"#unreadable, a point of GtLLifecycleHook class>>#points (its actionsAt:for:), #imageArguments (its imageArgumentsFor:) or #prompt (its promptFor:given:)."

	^ entry
]

{ #category : 'accessing' }
GtLLifecycleHookProblem >> hookType [
	^ hookType
]

{ #category : 'testing' }
GtLLifecycleHookProblem >> isSameAs: aProblem [
	^ self asFact = aProblem asFact
]

{ #category : 'accessing' }
GtLLifecycleHookProblem >> message [
	^ message
]

{ #category : 'printing' }
GtLLifecycleHookProblem >> printOn: aStream [
	aStream nextPutAll: self text
]

{ #category : 'initialization' }
GtLLifecycleHookProblem >> setHookType: aType role: aRole entry: anEntry message: aString [
	hookType := aType.
	role := aRole.
	entry := anEntry.
	message := aString
]

{ #category : 'accessing' }
GtLLifecycleHookProblem >> text [
	"The problem as the work session's row says it."

	| aHook |
	aHook := (role = #preCopyHook
			ifTrue: [ 'the pre-copy hook ' ]
			ifFalse: [ 'the lifecycle hook ' ]) , hookType.
	entry = #unreadable
		ifTrue: [ ^ aHook , ' cannot be read, so it adds no actions: ' , message ].
	entry = #imageArguments
		ifTrue: [ ^ aHook
				, ' fails to give its words for the image''s command line, so it adds none: '
				, message ].
	entry = #prompt
		ifTrue: [ ^ aHook , ' fails to change the first prompt, so the prompt stays as it was: '
				, message ].
	^ aHook , ' fails at ' , entry , ', so it adds no actions there: ' , message
]
