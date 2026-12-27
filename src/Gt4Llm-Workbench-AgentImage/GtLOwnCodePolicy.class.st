"
I am Keep its own code: an agent image keeps the workbench code it has, and only the client packages it lacks are loaded.

I keep only code of {{gtMethod:GtLOwnCodePolicy class>>#oldestOwnCodeVersion}} or above: older code writes the start time of its process in a form the workbench image does not read as its process, so such an image would never be seen ready. Kept code is checked only by its code version, not package by package.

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
	"The oldest code version of workbench code that an agent image may keep as its own: the code of the agent-image packages (GtLWorkbenchPackages class>>agentImagePackageNames; before they were split, of the one package Gt4Llm-Workbench-AgentImage). Code of an older version writes a process identity that the workbench image does not read as its process (GtLStartupRun class>>#codeVersion)."

	^ 5
]

{ #category : 'form' }
GtLOwnCodePolicy >> formChoice [
	^ #own
]

{ #category : 'startup script' }
GtLOwnCodePolicy >> loadDecisionSourceWithDigest: aDigest [
	"Keeps workbench code of the oldest own code version or above; refuses an image without workbench code or with older code (code from before code versions counts as 0)."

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
		, (self label , ' needs workbench code in the agent image, and it has none' , aRemedy) printString
		, ' ]
	ifFalse: [ | aVersion |
		aVersion := (aRunClass respondsTo: #codeVersion) ifTrue: [ aRunClass codeVersion ] ifFalse: [ 0 ].
		'
		, (self label , ' needs code version ' , anOldest , ' or above, and the agent image has code version ') printString
		, ' , (aVersion = 0 ifTrue: [ ''0, from before code versions'' ] ifFalse: [ aVersion printString ]) , '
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
