"
I am the examples of the load decision of each GtLCodeSync, evaluated with fake run classes (GtLFakeImageRunClass, GtLFakeVersionedImageRunClass) of older, equal and newer images and of an image without workbench code, and of the manager saying that same decision before a start. A spec without a code sync pushes.
"
Class {
	#name : 'GtLCodeSyncExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Session-Examples',
	#package : 'Gt4Llm-Workbench-Session',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLCodeSyncExamples >> codeSyncTextsNameTheCodeVersion [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the code-sync texts say what their number is: the manager''s workbench code at code version N and an image with workbench code at code version M, never a bare version nor code of code; the Code view of the image''s code says what a code version is, and a click on that row opens the explanation'>
	| aCurrent anOlder aSame theTexts aView theFacts anExplanation |
	aCurrent := self current printString.
	anOlder := GtLSessionImageCode version: self current - 1 origin: 'its status'.
	aSame := GtLSessionImageCode version: self current origin: 'its status'.
	self
		assert: (GtLPushCodeSync new outcomeFor: anOlder)
		equals: 'the manager''s workbench code at code version ' , aCurrent
				, ' is pushed into an image with workbench code at code version '
				, (self current - 1) printString , ' (its status)'.
	self
		assert: (GtLPushWhenOlderCodeSync new outcomeFor: aSame)
		equals: 'the image keeps its workbench code at code version ' , aCurrent
				, ' (its status); the manager''s is at code version ' , aCurrent.
	theTexts := {GtLPushCodeSync new.
			GtLPushWhenOlderCodeSync new.
			GtLNoCodeSync new}
			flatCollect: [ :aSync | 
				{anOlder.
					aSame.
					GtLSessionImageCode unknown: 'an existing installation'.
					GtLSessionImageCode none: 'a release from before the workbench'}
					collect: [ :aCode | aSync outcomeFor: aCode ] ].
	self
		assert: (theTexts
				noneSatisfy: [ :each | 
					(each includesSubstring: '(version ')
						or: [ each includesSubstring: 'code of code' ] ]).
	anExplanation := GtLSessionImageCode codeVersionExplanation.
	aView := anOlder gtFactsFor: GtPhlowEmptyView new.
	theFacts := aView itemsProviderComputation value.
	self
		assert: (theFacts collect: [ :each | each key ]) asArray
		equals: #('Workbench code' 'Code version of the image' 'Code version of this manager' 'Pushed digest' 'Known from' 'What a code version is').
	self assert: theFacts last value equals: anExplanation.
	self
		assert: (aView transformation transformedValueFrom: theFacts last selection: #(6))
		equals: anExplanation.
	^ theTexts
]

{ #category : 'examples' }
GtLCodeSyncExamples >> codeSyncsSayWhatTheyDoWithTheImagesCode [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 before a start the manager says what each code sync will do by evaluating the startup script''s own load decision with what it knows of the image''s code, and how it knows; a code sync is refused only where the manager knows that the image has no workbench code; where it knows too little, it says what the start decides'>
	| theFacts theDecisions theOutcomes |
	theFacts := {GtLSessionImageCode none: 'a release from before the workbench'.
			GtLSessionImageCode version: self current - 1 origin: 'its status'.
			GtLSessionImageCode version: self current origin: 'its status'.
			(GtLSessionImageCode version: self current origin: 'its status')
				codeDigest: 'another-managers-digest';
				yourself.
			GtLSessionImageCode version: self current + 1 origin: 'its status'.
			GtLSessionImageCode version: nil origin: 'a release with the workbench'.
			GtLSessionImageCode unknown: 'an existing installation'}.
	theDecisions := {GtLPushCodeSync new -> #(#load #load #load nil #load nil nil).
			GtLPushWhenOlderCodeSync new -> #(#load #load #keep nil #keep nil nil).
			GtLNoCodeSync new -> #(#refuse #keep #keep #keep #keep nil nil)}.
	theOutcomes := OrderedDictionary new.
	theDecisions
		do: [ :aPair | 
			theFacts
				withIndexDo: [ :aCode :anIndex | 
					| aDecision anOutcome |
					aDecision := aPair key decisionFor: aCode.
					anOutcome := aPair key outcomeFor: aCode.
					self assert: aDecision equals: (aPair value at: anIndex).
					self
						assert: (anOutcome beginsWith: (self outcomeStartOf: aDecision))
						description: [ anOutcome ].
					self assert: (anOutcome includesSubstring: aCode origin).
					self
						assert: (aPair key problemsWith: aCode) notEmpty
						equals: aDecision = #refuse.
					theOutcomes at: aPair key label , ' · ' , aCode printString put: anOutcome ] ].
	^ theOutcomes
]

{ #category : 'private' }
GtLCodeSyncExamples >> current [
	^ GtLStartupRun codeVersion
]

{ #category : 'private' }
GtLCodeSyncExamples >> decisionOf: aCodeSync for: aRunClassOrNil [
	"What the startup script's load decision answers in an image whose GtLStartupRun class is aRunClassOrNil: #load, #keep or #refuse."

	^ (self class compiler
		evaluate: (aCodeSync loadDecisionSourceWithDigest: self managerDigest))
		value: aRunClassOrNil
]

{ #category : 'private' }
GtLCodeSyncExamples >> managerDigest [
	^ 'the-managers-digest'
]

{ #category : 'examples' }
GtLCodeSyncExamples >> noneKeepsTheImagesCodeAndRefusesAnImageWithout [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 none keeps the image''s own workbench code, also an older or newer one, and refuses an image without workbench code; the startup script fails the start with the refusal''s reason'>
	| aSync |
	aSync := GtLNoCodeSync new.
	self assert: (self decisionOf: aSync for: nil) equals: #refuse.
	self
		assert: (self decisionOf: aSync for: GtLFakeImageRunClass ownCode)
		equals: #keep.
	self
		assert: (self
				decisionOf: aSync
				for: (GtLFakeVersionedImageRunClass version: self current + 1))
		equals: #keep.
	self assert: (aSync refusalText includesSubstring: 'no workbench code').
	^ aSync
]

{ #category : 'private' }
GtLCodeSyncExamples >> outcomeStartOf: aDecisionOrNil [
	"How the sentence of a decision begins; an undecided one says what the start decides."

	aDecisionOrNil = #load
		ifTrue: [ ^ 'the manager''s workbench code at code version ' , self current printString
				, ' is pushed into an image with ' ].
	aDecisionOrNil = #keep ifTrue: [ ^ 'the image keeps its ' ].
	aDecisionOrNil = #refuse ifTrue: [ ^ 'refused: the image has ' ].
	^ ''
]

{ #category : 'examples' }
GtLCodeSyncExamples >> pushLoadsWheneverTheDigestDiffers [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 push (what a spec without a code sync does, and the default for a copy of this manager image) loads the manager''s packages whenever the image''s loaded digest differs, whatever code the image has'>
	| aSync |
	aSync := GtLPushCodeSync new.
	self assert: (self decisionOf: aSync for: nil) equals: #load.
	self
		assert: (self
				decisionOf: aSync
				for: (GtLFakeImageRunClass pushedWithDigest: self managerDigest))
		equals: #keep.
	self
		assert: (self
				decisionOf: aSync
				for: (GtLFakeImageRunClass pushedWithDigest: 'an-older-digest'))
		equals: #load.
	self
		assert: (self
				decisionOf: aSync
				for: (GtLFakeVersionedImageRunClass version: self current + 1))
		equals: #load.
	^ aSync
]

{ #category : 'examples' }
GtLCodeSyncExamples >> pushWhenOlderNeverDowngradesTheImagesOwnCode [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 push when older loads the manager''s code only into an image whose code is older by code version (or has none); the image''s own code of the same or a newer version stays: never a downgrade'>
	| aSync |
	aSync := GtLPushWhenOlderCodeSync new.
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
						pushedWithDigest: 'a-newer-managers-digest'))
		equals: #keep.
	^ aSync
]

{ #category : 'examples' }
GtLCodeSyncExamples >> pushWhenOlderReplacesOtherPushedCodeOfItsVersion [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 code a manager pushed earlier with the same code version is pushed again when its digest differs, so later fixes of the manager reach the image; the image''s own code of that version stays'>
	| aSync |
	aSync := GtLPushWhenOlderCodeSync new.
	self
		assert: (self
				decisionOf: aSync
				for: (GtLFakeVersionedImageRunClass
						version: self current
						pushedWithDigest: 'an-earlier-push'))
		equals: #load.
	self
		assert: (self
				decisionOf: aSync
				for: (GtLFakeVersionedImageRunClass
						version: self current
						pushedWithDigest: self managerDigest))
		equals: #keep.
	^ aSync
]

{ #category : 'examples' }
GtLCodeSyncExamples >> pushWhenOlderReplacesTheCodeOfBeforeTheFormatReset [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the code of the format reset is code version 3: an image''s own code of version 2 reads session.json in the shape before the reset, so push when older loads the manager''s code over it'>
	| aSync |
	aSync := GtLPushWhenOlderCodeSync new.
	self assert: self current equals: 3.
	self
		assert: (self decisionOf: aSync for: (GtLFakeVersionedImageRunClass version: 2))
		equals: #load.
	self
		assert: (aSync decisionFor: (GtLSessionImageCode version: 2 origin: 'its status'))
		equals: #load.
	^ aSync
]

{ #category : 'examples' }
GtLCodeSyncExamples >> specWithoutCodeSyncPushes [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the code sync is an additive key of the spec''s image record: a spec from before the choice has none and pushes, as the manager did then; a chosen one round-trips by its type'>
	| anOlder aDictionary aChosen aRead |
	anOlder := GtLWorkSessionSpec
			fromDictionary: GtLWorkSessionSpec new asDictionary.
	self assert: anOlder chosenCodeSync isNil.
	self assert: anOlder codeSync class equals: GtLPushCodeSync.
	self assert: ((anOlder asDictionary at: 'image') includesKey: 'codeSync') not.
	aChosen := GtLWorkSessionSpec new
			codeSync: GtLNoCodeSync new;
			yourself.
	aDictionary := aChosen asDictionary.
	self
		assert: ((aDictionary at: 'image') at: 'codeSync')
		equals: (OrderedDictionary with: 'type' -> 'none').
	aRead := GtLWorkSessionSpec fromDictionary: aDictionary.
	self assert: aRead codeSync class equals: GtLNoCodeSync.
	self assert: aRead unknownImageKeys isEmpty.
	^ aRead
]

{ #category : 'examples' }
GtLCodeSyncExamples >> statusTellsTheCodeVersionTheImageRuns [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the image''s status carries the code version of the code it runs, so the manager learns it after a start; a status of code from before code versions counts as version 0'>
	| aDirectory aStatus aCode anOlderStatus |
	aDirectory := GtLWorkbenchSessionExamples new descriptorDirectory.
	(GtLWorkbenchSessionExamples new
		startupRunOn: aDirectory
		environment: GtLFakeSessionImageEnvironment new) runOnce.
	aStatus := GtLImageStatus readFromDirectory: aDirectory.
	self assert: aStatus codeVersion equals: self current.
	aCode := GtLSessionImageCode fromStatus: aStatus.
	self assert: aCode isKnownWithWorkbenchCode.
	self assert: aCode codeVersion equals: self current.
	anOlderStatus := GtLImageStatus
			fromDictionary: (aStatus asDictionary
					removeKey: 'codeVersion';
					yourself).
	self
		assert: (GtLSessionImageCode fromStatus: anOlderStatus) codeVersion
		equals: 0.
	^ aCode
]
