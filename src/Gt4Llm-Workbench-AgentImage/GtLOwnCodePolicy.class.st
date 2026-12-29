"
I am Keep its own code: an agent image keeps the workbench code it has, and only the client packages it lacks are loaded.

I keep only code of {{gtMethod:GtLOwnCodePolicy class>>#oldestOwnCodeVersion}} or above: older code may write what the workbench image does not read, so such an image would never be seen ready. Kept code is checked only by its code version, not package by package.

An image without workbench code, or with older code, cannot start this way. My refusal is one text built by {{gtMethod:GtLOwnCodePolicy>>#refusalTextSource}}: it names the image's code version and the two other choices. The startup script fails with it, and the workbench image refuses the start with the same text when it already knows the image's code (a release without workbench code, the status of an earlier start).
"
Class {
	#name : 'GtLOwnCodePolicy',
	#superclass : 'GtLCodePolicy',
	#category : 'Gt4Llm-Workbench-AgentImage-Model',
	#package : 'Gt4Llm-Workbench-AgentImage',
	#tag : 'Model'
}

{ #category : 'form' }
GtLOwnCodePolicy class >> formLabel [
	<gtLWorkbenchFormChoice: 30>
	^ 'Keep its own code'
]

{ #category : 'persistence' }
GtLOwnCodePolicy class >> jsonType [
	^ 'own'
]

{ #category : 'accessing' }
GtLOwnCodePolicy class >> oldestOwnCodeVersion [
	"The oldest code version of workbench code that an agent image may keep as its own: the code of the agent-image packages (GtLWorkbenchPackages class>>agentImagePackageNames). Code of an older version reads none of the files this workbench image writes (GtLAgentImageStartup class>>#codeVersion). Raise it with the code version when older code would write what the workbench image does not read."

	^ 7
]

{ #category : 'form' }
GtLOwnCodePolicy >> formChoice [
	^ #own
]

{ #category : 'startup script' }
GtLOwnCodePolicy >> loadDecisionSourceWithDigest: aDigest [
	"Keeps workbench code of the oldest own code version or above; refuses an image without workbench code or with older code (code that names no code version counts as 0)."

	^ '[ :aRunClass | (aRunClass isNil or: [ ((aRunClass respondsTo: #codeVersion) ifTrue: [ aRunClass codeVersion ] ifFalse: [ 0 ]) < '
		, self class oldestOwnCodeVersion printString
		, ' ]) ifTrue: [ #refuse ] ifFalse: [ #keep ] ]'
]

{ #category : 'startup script' }
GtLOwnCodePolicy >> refusalTextSource [
	"Two reasons, each one sentence that names my label once: the image has no workbench code, or code older than the oldest own code version, which the text names."

	| aRemedy anOldest |
	aRemedy := ': choose ' , self remedyText.
	anOldest := self class oldestOwnCodeVersion printString.
	^ '[ :aRunClass | aRunClass isNil
	ifTrue: [ '
		, (self label , ' needs workbench code in the agent image, and it has none'
				, aRemedy) printString
		, ' ]
	ifFalse: [ | aVersion |
		aVersion := (aRunClass respondsTo: #codeVersion) ifTrue: [ aRunClass codeVersion ] ifFalse: [ 0 ].
		'
		, (self label , ' needs code version ' , anOldest
				, ' or above, and the agent image has code version ') printString
		, ' , (aVersion = 0 ifTrue: [ ''0 (its code names none)'' ] ifFalse: [ aVersion printString ]) , '
		, aRemedy printString , ' ] ]'
]

{ #category : 'startup script' }
GtLOwnCodePolicy >> remedyText [
	"The two other choices, by their labels, as my refusals offer them."

	^ GtLWorkbenchImageCodePolicy formLabel , ' or ' , GtLNewerCodePolicy formLabel
]

{ #category : 'accessing' }
GtLOwnCodePolicy >> summaryText [
	^ 'keeps its own code'
]

{ #category : 'predicting' }
GtLOwnCodePolicy >> undecidedOutcomeFor: anAgentImageCode [
	^ 'keeps the image''s own code, and the start fails unless it is at code version '
		, self class oldestOwnCodeVersion printString , ' or above; the image has '
		, anAgentImageCode description
]
