"
I am the spec's choice of how the workbench code reaches a session image: push at every start where the image's code differs (GtLPushCodeSync), push only when the image's code is older or missing (GtLPushWhenOlderCodeSync, the default of every image source but a copy of this manager image), or keep the image's own code (GtLNoCodeSync). My rule (loadDecisionSourceWithDigest:) is plain code that the startup script evaluates in the session image before any workbench code runs there, answering #load, #keep or #refuse. The manager evaluates the same rule with what it knows of the image's code (a GtLSessionImageCode), so that it says before a start what will happen and the two sides cannot disagree.
"
Class {
	#name : 'GtLCodeSync',
	#superclass : 'GtLWorkbenchStrategy',
	#category : 'Gt4Llm-Workbench-Session-Model',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Model'
}

{ #category : 'testing' }
GtLCodeSync class >> isAbstract [
	^ self == GtLCodeSync
]

{ #category : 'persistence' }
GtLCodeSync class >> jsonRole [
	^ #codeSync
]

{ #category : 'predicting' }
GtLCodeSync >> decisionFor: aSessionImageCode [
	"My load decision with what the manager knows of the image's code, or nil when that does not decide it. The manager's digest is known only once it exports its code: the decision counts when it is the same for a digest other than the one a manager pushed and for that one."

	| theDigests theDecisions |
	aSessionImageCode isKnownEnoughForALoadDecision ifFalse: [ ^ nil ].
	theDigests := aSessionImageCode codeDigest
			ifNil: [ {''} ]
			ifNotNil: [ :aDigest | 
				{''.
					aDigest} ].
	theDecisions := (theDigests
			collect: [ :aDigest | 
				(self class compiler evaluate: (self loadDecisionSourceWithDigest: aDigest))
					value: aSessionImageCode asImagesRunClass ]) asSet.
	^ theDecisions size = 1 ifTrue: [ theDecisions anyOne ] ifFalse: [ nil ]
]

{ #category : 'form' }
GtLCodeSync >> formChoice [
	^ self subclassResponsibility
]

{ #category : 'testing' }
GtLCodeSync >> isSameChoiceAs: aCodeSync [
	"The same choice of the Code sync page: of the same type, whatever its parameters."

	^ self class jsonType = aCodeSync class jsonType
]

{ #category : 'accessing' }
GtLCodeSync >> label [
	^ self class formLabel
]

{ #category : 'startup script' }
GtLCodeSync >> loadDecisionSourceWithDigest: aDigest [
	"The source of a block that the startup script evaluates with the image's GtLStartupRun class, or nil when the image has no workbench code: #load loads the manager's workbench packages, #keep keeps the image's, #refuse fails the start (refusalText). It runs before any workbench code in the image, also in an image without the workbench. It is my only rule: the manager evaluates it too, with what it knows of the image's code (decisionFor:)."

	^ self subclassResponsibility
]

{ #category : 'private' }
GtLCodeSync >> managerCodeText [
	"The manager's workbench code, named with its code version (GtLSessionImageCode class>>#codeVersionExplanation says what that number is)."

	^ 'the manager''s workbench code at code version '
		, self managerCodeVersion printString
]

{ #category : 'private' }
GtLCodeSync >> managerCodeVersion [
	^ GtLStartupRun codeVersion
]

{ #category : 'predicting' }
GtLCodeSync >> outcomeFor: aSessionImageCode [
	"What I will do at the next start, as a sentence that says how the manager knows the image's code."

	| aDecision |
	aDecision := (self decisionFor: aSessionImageCode)
			ifNil: [ ^ self undecidedOutcomeFor: aSessionImageCode ].
	aDecision = #load
		ifTrue: [ ^ self managerCodeText , ' is pushed into an image with '
				, aSessionImageCode description ].
	aDecision = #keep
		ifTrue: [ ^ 'the image keeps its ' , aSessionImageCode description
				, '; the manager''s is at code version '
				, self managerCodeVersion printString ].
	^ 'refused: the image has ' , aSessionImageCode description
		, ', and the work session keeps the image''s own code: push the manager''s code'
]

{ #category : 'validating' }
GtLCodeSync >> problemsWith: aSessionImageCode [
	"Why the image cannot start with me, as far as the manager knows its code before the start: my load decision refuses it."

	(self decisionFor: aSessionImageCode) = #refuse ifFalse: [ ^ #() ].
	^ {'the image has ' , aSessionImageCode description
			, ': it cannot keep its own code; push the manager''s code'}
]

{ #category : 'startup script' }
GtLCodeSync >> refusalText [
	"Why the startup script fails when my load decision refuses the image."

	^ 'the image has no workbench code, and the work session keeps the image''s own (Workbench code: '
		, self label , '): push the manager''s code instead'
]

{ #category : 'accessing' }
GtLCodeSync >> summaryText [
	"How the summaries name me, mid-sentence."

	^ self subclassResponsibility
]

{ #category : 'predicting' }
GtLCodeSync >> undecidedOutcomeFor: aSessionImageCode [
	"What I do when the manager does not know enough of the image's code to decide before the start."

	^ self subclassResponsibility
]
