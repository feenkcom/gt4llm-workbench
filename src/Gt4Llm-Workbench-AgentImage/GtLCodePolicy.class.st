"
I am the rule that decides, at every start of an agent image, which workbench code it runs: its own or the workbench image's. The form shows me as the field Agent image code of a work session's spec.

My three choices:
- {{gtClass:GtLWorkbenchImageCodePolicy}}, Take the workbench image's code: the image loads the workbench image's workbench packages whenever its loaded code differs, a downgrade included. A spec that names no code policy falls back to it ({{gtMethod:GtLWorkSessionSpec>>#codePolicy}}), and a new request for a copy of the workbench image proposes it.
- {{gtClass:GtLNewerCodePolicy}}, Take it if newer, what every other new request proposes: it loads them only when the image's own code is older or missing, so a newer release is never downgraded.
- {{gtClass:GtLOwnCodePolicy}}, Keep its own code: the image keeps its code, which must be of a recent enough code version, else the start is refused.

My rule is plain code: {{gtMethod:GtLCodePolicy>>#loadDecisionSourceWithDigest:}} is the source of a block that the startup script evaluates in the agent image before any workbench code runs there, also in an image without workbench code. It answers #load, #keep or #refuse, and a refusal fails the start with the text of {{gtMethod:GtLCodePolicy>>#refusalTextSource}}. Images are compared by {{gtMethod:GtLAgentImageStartup class>>#codeVersion}}.

The workbench image evaluates the same sources with what it knows of the image's code, a {{gtClass:GtLAgentImageCode}}: {{gtMethod:GtLCodePolicy>>#outcomeFor:}} says before a start what will happen, and {{gtMethod:GtLCodePolicy>>#problemsWith:}} refuses a start that the image would refuse. So both sides decide by one rule and say one text.
"
Class {
	#name : 'GtLCodePolicy',
	#superclass : 'GtLTypedRecord',
	#category : 'Gt4Llm-Workbench-AgentImage-Model',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Model'
}

{ #category : 'testing' }
GtLCodePolicy class >> isAbstract [
	^ self == GtLCodePolicy
]

{ #category : 'persistence' }
GtLCodePolicy class >> jsonRole [
	^ #codePolicy
]

{ #category : 'predicting' }
GtLCodePolicy >> decisionFor: anAgentImageCode [
	"My load decision with what the workbench image knows of the image's code, or nil when that does not decide it. The workbench image's digest is known only once it exports its code: the decision counts when it is the same for a digest other than the one a workbench image loaded and for that one."

	| theDigests theDecisions |
	anAgentImageCode isKnownEnoughForALoadDecision ifFalse: [ ^ nil ].
	theDigests := anAgentImageCode codeDigest
			ifNil: [ {''} ]
			ifNotNil: [ :aDigest | 
				{''.
					aDigest} ].
	theDecisions := (theDigests
			collect: [ :aDigest | 
				(self class compiler evaluate: (self loadDecisionSourceWithDigest: aDigest))
					value: anAgentImageCode asImagesRunClass ]) asSet.
	^ theDecisions size = 1 ifTrue: [ theDecisions anyOne ] ifFalse: [ nil ]
]

{ #category : 'predicting' }
GtLCodePolicy >> downgradeTextFor: anAgentImageCode [
	^ 'replaces the image''s newer code with ' , self workbenchImageCodeText
		, ', a downgrade; the image has ' , anAgentImageCode description
]

{ #category : 'form' }
GtLCodePolicy >> formChoice [
	^ self subclassResponsibility
]

{ #category : 'views' }
GtLCodePolicy >> gtPolicyFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Code policy';
		priority: 5;
		question: 'Which workbench code does an agent image of this policy run, in the words of the form and of the summaries?';
		items: [ {'Choice' -> self formChoice.
				'Label' -> self label.
				'In a summary' -> self summaryText} ];
		column: 'Fact'
			text: [ :each | each key ]
			width: 140;
		column: 'Value' text: [ :each | GtLViewText of: each value ]
]

{ #category : 'private' }
GtLCodePolicy >> isDowngradeOf: anAgentImageCode [
	"Whether loading the workbench image's code replaces newer workbench code of the image."

	^ anAgentImageCode codeVersion notNil
		and: [ anAgentImageCode codeVersion > self workbenchImageCodeVersion ]
]

{ #category : 'testing' }
GtLCodePolicy >> isSameChoiceAs: aCodePolicy [
	"The same choice of the Code policy page: of the same type, whatever its parameters."

	^ self class jsonType = aCodePolicy class jsonType
]

{ #category : 'accessing' }
GtLCodePolicy >> label [
	^ self class formLabel
]

{ #category : 'startup script' }
GtLCodePolicy >> loadDecisionSourceWithDigest: aDigest [
	"The source of a block that the startup script evaluates with the image's GtLAgentImageStartup class, or nil when the image has no workbench code: #load loads the workbench image's workbench packages, #keep keeps the image's, #refuse fails the start with the reason of refusalTextSource. It runs before any workbench code in the image, also in an image without the workbench. It is my only rule: the workbench image evaluates it too, with what it knows of the image's code (decisionFor:)."

	^ self subclassResponsibility
]

{ #category : 'predicting' }
GtLCodePolicy >> outcomeFor: anAgentImageCode [
	"What I will do at the next start, as a sentence that starts with what I do and says how the workbench image knows the image's code."

	| aDecision |
	aDecision := (self decisionFor: anAgentImageCode)
			ifNil: [ ^ self undecidedOutcomeFor: anAgentImageCode ].
	aDecision = #load
		ifTrue: [ ^ (self isDowngradeOf: anAgentImageCode)
				ifTrue: [ self downgradeTextFor: anAgentImageCode ]
				ifFalse: [ 'loads ' , self workbenchImageCodeText , ' into an image with '
						, anAgentImageCode description ] ].
	aDecision = #keep
		ifTrue: [ ^ 'keeps the image''s ' , anAgentImageCode description
				, '; the workbench image''s code is at code version '
				, self workbenchImageCodeVersion printString ].
	^ 'refused: ' , (self refusalTextFor: anAgentImageCode)
]

{ #category : 'validating' }
GtLCodePolicy >> problemsWith: anAgentImageCode [
	"Why the image cannot start with me, as far as the workbench image knows its code before the start: my load decision refuses it, with the text the startup script would fail with."

	(self decisionFor: anAgentImageCode) = #refuse ifFalse: [ ^ #() ].
	^ {self refusalTextFor: anAgentImageCode}
]

{ #category : 'validating' }
GtLCodePolicy >> refusalTextFor: anAgentImageCode [
	"The refusal of my refusalTextSource for the image's code as the workbench image knows it, followed by how it knows it."

	^ ((self class compiler evaluate: self refusalTextSource)
		value: anAgentImageCode asImagesRunClass) , ' (' , anAgentImageCode origin
		, ')'
]

{ #category : 'startup script' }
GtLCodePolicy >> refusalTextSource [
	"The source of a block that the startup script evaluates with the image's GtLAgentImageStartup class (or nil) when my load decision refuses the image: it answers why. Like the load decision it is plain code that names no workbench class, and the workbench image evaluates it too (refusalTextFor:), so both sides say one text. A policy that never refuses keeps this one, which no decision reaches."

	^ '[ :aRunClass | ''refused'' ]'
]

{ #category : 'accessing' }
GtLCodePolicy >> summaryText [
	"How the summaries name me, mid-sentence."

	^ self subclassResponsibility
]

{ #category : 'predicting' }
GtLCodePolicy >> undecidedOutcomeFor: anAgentImageCode [
	"What I do when the workbench image does not know enough of the image's code to decide before the start."

	^ self subclassResponsibility
]

{ #category : 'private' }
GtLCodePolicy >> workbenchImageCodeText [
	"The workbench image's workbench code, named with its code version (GtLAgentImageCode class>>#codeVersionExplanation says what that number is)."

	^ 'the workbench image''s code at code version '
		, self workbenchImageCodeVersion printString
]

{ #category : 'private' }
GtLCodePolicy >> workbenchImageCodeVersion [
	^ GtLAgentImageStartup codeVersion
]
