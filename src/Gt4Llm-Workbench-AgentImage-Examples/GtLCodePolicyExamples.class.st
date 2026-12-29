"
I test which workbench code an agent image runs under each {{gtClass:GtLCodePolicy}}, and that the workbench image predicts the same before a start.

The decisions are evaluated as the startup script evaluates them, with fake {{gtClass:GtLAgentImageStartup}} classes of an image's code ({{gtClass:GtLFakeImageRunClass}}, {{gtClass:GtLFakeVersionedImageRunClass}}) or nil for an image without workbench code. They cover:
- Take the workbench image's code: loads whenever the digest differs, newer code included ({{gtMethod:GtLCodePolicyExamples>>#workbenchImageCodeLoadsWheneverTheDigestDiffers}}); a spec without a code policy falls back to it
- Take it if newer: it loads into older or missing code, or code of the same version loaded with another digest, and never over the image's own code of the same or a newer version ({{gtMethod:GtLCodePolicyExamples>>#newerPolicyNeverDowngradesTheImagesOwnCode}})
- code below {{gtMethod:GtLOwnCodePolicy class>>#oldestOwnCodeVersion}}, which reads none of the files this workbench image writes, is never kept: Take the workbench image's code and Take it if newer load over it, and Keep its own code refuses it ({{gtMethod:GtLCodePolicyExamples>>#codeOfTheVersionsBeforeSevenIsNeverKept}})
- Keep its own code: keeps code of the oldest own code version or above and refuses the rest with a text that names the image's version ({{gtMethod:GtLCodePolicyExamples>>#ownKeepsCodeOfTheOldestOwnVersionOrAboveAndRefusesTheRest}})
- the prediction: the workbench image predicts each decision from a {{gtClass:GtLAgentImageCode}}, its texts name the code version, and an image's status carries that version

{{gtExample:GtLCodePolicyExamples>>#codePoliciesSayWhatTheyDoWithTheImagesCode|codeExpanded=false|previewExpanded=true|previewHeight=250}}

{{gtExample:GtLCodePolicyExamples>>#statusTellsTheCodeVersionTheImageRuns|codeExpanded=false|previewExpanded=true|previewHeight=200}}
"
Class {
	#name : 'GtLCodePolicyExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-AgentImage-Examples-Model',
	#package : 'Gt4Llm-Workbench-AgentImage-Examples',
	#tag : 'Model'
}

{ #category : 'examples' }
GtLCodePolicyExamples >> codeOfTheVersionsBeforeSevenIsNeverKept [
	"Code versions 1 to 5 are the code from before the file formats started again at 1, code version 6 named its startup class otherwise, and code version 0 is code that names none: none of it reads the files or answers the sources of this workbench image. Take the workbench image's code and Take it if newer load over it, and Keep its own code refuses it with a text that names its version; the image's own code of code version 7 is kept by Take it if newer and Keep its own code. The startup script's decision and the workbench image's prediction agree."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 no code policy keeps workbench code of code versions 0 to 6: Take the workbench image''s code and Take it if newer load the workbench image''s code over it, Keep its own code refuses it with a text that names its code version; the image''s own code of code version 7 is kept by Take it if newer and Keep its own code'>
	| thePolicies theRows aRefusal |
	self assert: self current equals: 7.
	self assert: GtLOwnCodePolicy oldestOwnCodeVersion equals: 7.
	thePolicies := {GtLWorkbenchImageCodePolicy new.
			GtLNewerCodePolicy new.
			GtLOwnCodePolicy new}.
	aRefusal := self class compiler
			evaluate: GtLOwnCodePolicy new refusalTextSource.
	theRows := OrderedDictionary new.
	0
		to: 7
		do: [ :aVersion | 
			| aRunClass aCode isBeforeSeven theDecisions |
			isBeforeSeven := aVersion < 7.
			aRunClass := GtLFakeVersionedImageRunClass version: aVersion.
			aCode := GtLAgentImageCode version: aVersion origin: 'its status'.
			theDecisions := thePolicies
					collect: [ :each | self decisionOf: each for: aRunClass ].
			self
				assert: theDecisions
				equals: (isBeforeSeven
						ifTrue: [ #(#load #load #refuse) ]
						ifFalse: [ #(#load #keep #keep) ]).
			self
				assert: (thePolicies collect: [ :each | each decisionFor: aCode ])
				equals: theDecisions.
			isBeforeSeven
				ifTrue: [ self
						assert: (GtLNewerCodePolicy new outcomeFor: aCode)
						equals: 'loads the workbench image''s code at code version 7 into an image with workbench code at code version '
								, aVersion printString , ' (its status)'.
					self
						assert: (aRefusal value: aRunClass)
						equals: 'Keep its own code needs code version 7 or above, and the agent image has code version '
								, (aVersion = 0
										ifTrue: [ '0 (its code names none)' ]
										ifFalse: [ aVersion printString ])
								, ': choose Take the workbench image''s code or Take it if newer' ].
			theRows
				at: 'code version ' , aVersion printString
				put: (thePolicies collect: [ :each | each outcomeFor: aCode ]) ].
	^ theRows
]

{ #category : 'examples' }
GtLCodePolicyExamples >> codePoliciesSayWhatTheyDoWithTheImagesCode [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 before a start the workbench image says what each code policy will do by evaluating the startup script''s own load decision with what it knows of the image''s code, and how it knows; Keep its own code is refused only where the workbench image knows that the image has no workbench code or code below the oldest own code version; where it knows too little, it says what the start decides'>
	| theFacts theDecisions theOutcomes |
	theFacts := {GtLAgentImageCode none: 'a release from before the workbench'.
			GtLAgentImageCode
				version: GtLOwnCodePolicy oldestOwnCodeVersion - 1
				origin: 'its status'.
			GtLAgentImageCode version: self current origin: 'its status'.
			(GtLAgentImageCode version: self current origin: 'its status')
				codeDigest: 'another-workbench-images-digest';
				yourself.
			GtLAgentImageCode version: self current + 1 origin: 'its status'.
			GtLAgentImageCode version: nil origin: 'a release with the workbench'.
			GtLAgentImageCode unknown: 'an existing installation'}.
	theDecisions := {GtLWorkbenchImageCodePolicy new
				-> #(#load #load #load nil #load nil nil).
			GtLNewerCodePolicy new -> #(#load #load #keep nil #keep nil nil).
			GtLOwnCodePolicy new -> #(#refuse #refuse #keep #keep #keep nil nil)}.
	theOutcomes := OrderedDictionary new.
	theDecisions
		do: [ :aPair | 
			theFacts
				withIndexDo: [ :aCode :anIndex | 
					| aDecision anOutcome aStart |
					aDecision := aPair key decisionFor: aCode.
					anOutcome := aPair key outcomeFor: aCode.
					self assert: aDecision equals: (aPair value at: anIndex).
					aStart := (aDecision = #load
							and: [ aCode codeVersion notNil and: [ aCode codeVersion > self current ] ])
							ifTrue: [ 'replaces the image''s newer code with ' ]
							ifFalse: [ self outcomeStartOf: aDecision ].
					self assert: (anOutcome beginsWith: aStart) description: [ anOutcome ].
					self assert: (anOutcome includesSubstring: aCode origin).
					self
						assert: (aPair key problemsWith: aCode) notEmpty
						equals: aDecision = #refuse.
					theOutcomes at: aPair key label , ' · ' , aCode printString put: anOutcome ] ].
	^ theOutcomes
]

{ #category : 'examples' }
GtLCodePolicyExamples >> codePolicyTextsNameTheCodeVersion [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the code-policy texts say what their number is: the workbench image''s code at code version N and an image with workbench code at code version M, never a bare version nor code of code; the Code view of the image''s code says what a code version is, and a click on that row opens the explanation'>
	| aCurrent anOlder aSame theTexts aView theFacts anExplanation |
	aCurrent := self current printString.
	anOlder := GtLAgentImageCode version: self current - 1 origin: 'its status'.
	aSame := GtLAgentImageCode version: self current origin: 'its status'.
	self
		assert: (GtLWorkbenchImageCodePolicy new outcomeFor: anOlder)
		equals: 'loads the workbench image''s code at code version ' , aCurrent
				, ' into an image with workbench code at code version '
				, (self current - 1) printString , ' (its status)'.
	self
		assert: (GtLNewerCodePolicy new outcomeFor: aSame)
		equals: 'keeps the image''s workbench code at code version ' , aCurrent
				, ' (its status); the workbench image''s code is at code version '
				, aCurrent.
	theTexts := {GtLWorkbenchImageCodePolicy new.
			GtLNewerCodePolicy new.
			GtLOwnCodePolicy new}
			flatCollect: [ :aSync | 
				{anOlder.
					aSame.
					GtLAgentImageCode unknown: 'an existing installation'.
					GtLAgentImageCode none: 'a release from before the workbench'}
					collect: [ :aCode | aSync outcomeFor: aCode ] ].
	self
		assert: (theTexts
				noneSatisfy: [ :each | 
					(each includesSubstring: '(version ')
						or: [ each includesSubstring: 'code of code' ] ]).
	anExplanation := GtLAgentImageCode codeVersionExplanation.
	aView := anOlder gtFactsFor: GtPhlowEmptyView new.
	theFacts := aView itemsProviderComputation value.
	self
		assert: (theFacts collect: [ :each | each key ]) asArray
		equals: #('Workbench code' 'Code version of the image' 'Code version of this workbench image' 'Loaded digest' 'Known from' 'What a code version is').
	self assert: theFacts last value equals: anExplanation.
	self
		assert: (aView transformation transformedValueFrom: theFacts last selection: #(6))
		equals: anExplanation.
	^ theTexts
]

{ #category : 'private' }
GtLCodePolicyExamples >> current [
	^ GtLAgentImageStartup codeVersion
]

{ #category : 'private' }
GtLCodePolicyExamples >> decisionOf: aCodePolicy for: aRunClassOrNil [
	"What the startup script's load decision answers in an image whose GtLAgentImageStartup class is aRunClassOrNil: #load, #keep or #refuse."

	^ (self class compiler
		evaluate: (aCodePolicy loadDecisionSourceWithDigest: self workbenchImageDigest))
		value: aRunClassOrNil
]

{ #category : 'examples' }
GtLCodePolicyExamples >> newerPolicyNeverDowngradesTheImagesOwnCode [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 take it if newer loads the workbench image''s code only into an image whose code is older by code version (or has none); the image''s own code of the same or a newer version stays: never a downgrade'>
	| aSync |
	aSync := GtLNewerCodePolicy new.
	self assert: (self decisionOf: aSync for: nil) equals: #load.
	self
		assert: (self decisionOf: aSync for: GtLFakeImageRunClass ownCode)
		equals: #load.
	self
		assert: (self
				decisionOf: aSync
				for: (GtLFakeVersionedImageRunClass version: self current - 1))
		equals: #load.
	self
		assert: (self
				decisionOf: aSync
				for: (GtLFakeVersionedImageRunClass version: self current))
		equals: #keep.
	self
		assert: (self
				decisionOf: aSync
				for: (GtLFakeVersionedImageRunClass version: self current + 1))
		equals: #keep.
	self
		assert: (self
				decisionOf: aSync
				for: (GtLFakeVersionedImageRunClass
						version: self current + 1
						loadedWithDigest: 'a-newer-workbench-images-digest'))
		equals: #keep.
	^ aSync
]

{ #category : 'examples' }
GtLCodePolicyExamples >> newerPolicyReplacesOtherLoadedCodeOfItsVersion [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 code loaded earlier from a workbench image with the same code version is loaded again when its digest differs, so later fixes of the workbench image reach the image; the image''s own code of that version stays'>
	| aSync |
	aSync := GtLNewerCodePolicy new.
	self
		assert: (self
				decisionOf: aSync
				for: (GtLFakeVersionedImageRunClass
						version: self current
						loadedWithDigest: 'an-earlier-load'))
		equals: #load.
	self
		assert: (self
				decisionOf: aSync
				for: (GtLFakeVersionedImageRunClass
						version: self current
						loadedWithDigest: self workbenchImageDigest))
		equals: #keep.
	^ aSync
]

{ #category : 'private' }
GtLCodePolicyExamples >> outcomeStartOf: aDecisionOrNil [
	"How the sentence of a decision begins; an undecided one says what the start decides."

	aDecisionOrNil = #load
		ifTrue: [ ^ 'loads the workbench image''s code at code version '
				, self current printString , ' into an image with ' ].
	aDecisionOrNil = #keep ifTrue: [ ^ 'keeps the image''s ' ].
	aDecisionOrNil = #refuse ifTrue: [ ^ 'refused: Keep its own code needs ' ].
	^ ''
]

{ #category : 'examples' }
GtLCodePolicyExamples >> ownKeepsCodeOfTheOldestOwnVersionOrAboveAndRefusesTheRest [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 Keep its own code keeps the image''s own workbench code of the oldest own code version or above, also a newer one, and refuses an image without workbench code or with older code, also code from before code versions; the refusal text is built in the image'>
	| aPolicy aRefusal anOldest |
	aPolicy := GtLOwnCodePolicy new.
	anOldest := GtLOwnCodePolicy oldestOwnCodeVersion.
	self assert: (self decisionOf: aPolicy for: nil) equals: #refuse.
	self
		assert: (self decisionOf: aPolicy for: GtLFakeImageRunClass ownCode)
		equals: #refuse.
	self
		assert: (self
				decisionOf: aPolicy
				for: (GtLFakeVersionedImageRunClass version: anOldest - 1))
		equals: #refuse.
	self
		assert: (self decisionOf: aPolicy for: (GtLFakeVersionedImageRunClass version: anOldest))
		equals: #keep.
	self
		assert: (self
				decisionOf: aPolicy
				for: (GtLFakeVersionedImageRunClass version: self current + 1))
		equals: #keep.
	aRefusal := self class compiler evaluate: aPolicy refusalTextSource.
	self
		assert: ((aRefusal value: nil)
				beginsWith: 'Keep its own code needs workbench code in the agent image, and it has none').
	self
		assert: ((aRefusal value: (GtLFakeVersionedImageRunClass version: anOldest - 1))
				beginsWith: 'Keep its own code needs code version ' , anOldest printString
						, ' or above, and the agent image has code version '
						, (anOldest - 1) printString).
	^ aPolicy
]

{ #category : 'examples' }
GtLCodePolicyExamples >> specWithoutCodePolicyTakesTheWorkbenchImagesCode [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the code policy is an additive key of the spec''s image record: a spec from before the choice has none and takes the workbench image''s code, as the workbench image did then; a chosen one round-trips by its type'>
	| anOlder aDictionary aChosen aRead |
	anOlder := GtLWorkSessionSpec
			fromDictionary: GtLWorkSessionSpec new asDictionary.
	self assert: anOlder chosenCodePolicy isNil.
	self assert: anOlder codePolicy class equals: GtLWorkbenchImageCodePolicy.
	self assert: ((anOlder asDictionary at: 'image') includesKey: 'codePolicy') not.
	aChosen := GtLWorkSessionSpec new.
	aChosen image codePolicy: GtLOwnCodePolicy new.
	aDictionary := aChosen asDictionary.
	self
		assert: ((aDictionary at: 'image') at: 'codePolicy')
		equals: (OrderedDictionary with: 'type' -> 'own').
	aRead := GtLWorkSessionSpec fromDictionary: aDictionary.
	self assert: aRead codePolicy class equals: GtLOwnCodePolicy.
	self assert: aRead image unknownKeys isEmpty.
	^ aRead
]

{ #category : 'examples' }
GtLCodePolicyExamples >> statusTellsTheCodeVersionTheImageRuns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the image''s status carries the code version of the code it runs, so the workbench image learns it after a start; a status of code from before code versions counts as version 0'>
	| aDirectory aStatus aCode anOlderStatus |
	aDirectory := GtLAgentImagePackageExamples new descriptorDirectory.
	(GtLAgentImagePackageExamples new
		agentImageStartupOn: aDirectory
		environment: GtLFakeAgentImageEnvironment new) runOnce.
	aStatus := GtLStartupStatus readFromDirectory: aDirectory.
	self assert: aStatus codeVersion equals: self current.
	aCode := GtLAgentImageCode fromStatus: aStatus.
	self assert: aCode isKnownWithWorkbenchCode.
	self assert: aCode codeVersion equals: self current.
	anOlderStatus := GtLStartupStatus
			fromDictionary: (aStatus asDictionary
					removeKey: 'codeVersion';
					yourself).
	self
		assert: (GtLAgentImageCode fromStatus: anOlderStatus) codeVersion
		equals: 0.
	^ aCode
]

{ #category : 'examples' }
GtLCodePolicyExamples >> workbenchImageCodeLoadsWheneverTheDigestDiffers [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 Take the workbench image''s code (what a spec without a code policy does, and the default for a copy of this workbench image) loads the workbench image''s packages whenever the image''s loaded digest differs, whatever code the image has'>
	| aSync |
	aSync := GtLWorkbenchImageCodePolicy new.
	self assert: (self decisionOf: aSync for: nil) equals: #load.
	self
		assert: (self
				decisionOf: aSync
				for: (GtLFakeImageRunClass loadedWithDigest: self workbenchImageDigest))
		equals: #keep.
	self
		assert: (self
				decisionOf: aSync
				for: (GtLFakeImageRunClass loadedWithDigest: 'an-older-digest'))
		equals: #load.
	self
		assert: (self
				decisionOf: aSync
				for: (GtLFakeVersionedImageRunClass version: self current + 1))
		equals: #load.
	^ aSync
]

{ #category : 'private' }
GtLCodePolicyExamples >> workbenchImageDigest [
	^ 'the-workbench-images-digest'
]
