"
I am the examples of the code sync of a work session: whether a session image gets the manager's workbench code, and who then writes the agent folder. The examples cover each image source's default (never a downgrade), a choice of the request or the profile over it, and the refusals; the startup script's code-sync block runs, through the fake process runner, against fake images with no, older, equal or newer workbench code. Others show Change workbench code of a stopped work session and a newer session image working with this manager.
"
Class {
	#name : 'GtLWorkbenchCodeSyncExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Examples'
}

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> aBaselineWhoseSpecCannotBeReadIsSkipped [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.7 a baseline of the image whose spec cannot be read is skipped: the other baselines GT names still answer whether GT ships the workbench, and the manager never fails on it'>
	| aBroken aListing |
	aBroken := GtLFakeBrokenBaseline new.
	self assert: (GtLManagerGtBase namesListedBy: aBroken) isNil.
	aListing := [ :theBaselines | 
		[ :aName | 
		aName = 'Broken'
			ifTrue: [ GtLManagerGtBase namesListedBy: aBroken ]
			ifFalse: [ theBaselines at: aName ifAbsent: [ nil ] ] ] ].
	self
		assert: (GtLManagerGtBase
				gtShipsTheWorkbenchFrom: 'GToolkit'
				listing: (aListing
						value: (Dictionary new
								at: 'GToolkit' put: #('Broken' 'Gt4Llm2');
								at: 'Gt4Llm2' put: #('Gt4LlmCore' 'Gt4Llm-Workbench');
								yourself)))
		equals: true.
	self
		assert: (GtLManagerGtBase
				gtShipsTheWorkbenchFrom: 'GToolkit'
				listing: (aListing
						value: (Dictionary new
								at: 'GToolkit' put: #('Broken' 'Gt4Llm2');
								at: 'Gt4Llm2' put: #('Gt4LlmCore');
								yourself)))
		equals: false.
	^ aBroken
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> aLoadedWorkbenchBaselineAloneDoesNotMakeGtShipIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.7 the GT the manager runs on ships the workbench only by its own baselines: the workbench''s baseline loaded beside GT names the workbench packages, yet the walk from GT''s root baseline through the real baselines of the image never reaches it, so the manager''s GT does not ship the workbench'>
	| theAsked anAnswer |
	(GtLManagerGtBase namesListedByBaselineOf: 'Gt4LlmWorkbench')
		ifNotNil: [ :theNames | 
			self
				assert: (theNames includesAll: #('Gt4Llm-Workbench-Session' 'Gt4Llm-Workbench')) ].
	theAsked := OrderedCollection new.
	anAnswer := GtLManagerGtBase
			gtShipsTheWorkbenchFrom: 'GToolkit'
			listing: [ :aName | 
				theAsked add: aName.
				GtLManagerGtBase namesListedByBaselineOf: aName ].
	anAnswer
		ifNil: [ self assert: GtLManagerGtBase current shipsTheWorkbench isNil.
			^ 'BaselineOfGToolkit is not loaded: whether GT ships the workbench is unknown' ].
	self assert: anAnswer equals: false.
	self assert: (theAsked includes: 'Gt4Llm2').
	self assert: (theAsked includes: 'Gt4LlmWorkbench') not.
	self assert: GtLManagerGtBase current shipsTheWorkbench equals: false.
	^ theAsked
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> aRefusedChangeOfCodeSyncShowsItsReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a change of the workbench code that the queue refuses (another operation runs) shows the refusal on the Code sync page instead of staying at changing'>
	| aWorkSession aPage anOperation |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aPage := GtLCodeSyncPage workSession: aWorkSession.
	aWorkSession environment scheduler: GtLSteppedScheduler new.
	self assert: aWorkSession startImage isPending.
	anOperation := aPage choose: GtLPushCodeSync new.
	self assert: anOperation isRefused.
	self assert: aPage outcome equals: anOperation summary.
	self assert: aWorkSession spec codeSync class equals: GtLPushWhenOlderCodeSync.
	^ aPage
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> changeCodeSyncOfAStoppedWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the code sync of a stopped work session can be changed (Lifecycle: Change workbench code): the descriptor is written with it and the next start uses it, so a work session whose image cannot keep its own code is not lost; the change asks what Create asks'>
	| aFailed aChange aRefused aWorkbench aRequest aKnownWithout aBefore |
	aFailed := (self createWith: #none imageCode: nil) workSession.
	self assert: aFailed status state equals: GtLWorkSessionState stopped.
	self assert: (aFailed status allows: #changeCodeSync).
	aChange := aFailed
			submitOperation: #changeCodeSync
			with: GtLPushWhenOlderCodeSync new.
	self assert: aChange isDone description: [ aChange summary ].
	self
		assert: ((((GtLAtomicFile on: (aFailed fileNamed: GtLWorkSessionDescriptor fileName))
				readJson at: 'spec') at: 'image') at: 'codeSync')
		equals: (OrderedDictionary with: 'type' -> 'pushWhenOlder').
	self assert: aFailed startImage isDone.
	self
		assert: (aFailed workbench environment processRunner loadedPackageNames
				includes: GtLStartupRun package name asString).
	self
		assert: aFailed imageController readImageStatus codeVersion
		equals: GtLStartupRun codeVersion.
	aWorkbench := self workbenchWithFirstRelease: 'v1.2.0'.
	aWorkbench environment processRunner imageBehavior: #failsLoadingTheCode.
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			useReleaseImage: 'v1.1.721';
			yourself.
	aKnownWithout := (aWorkbench create: aRequest) workSession.
	aBefore := aKnownWithout spec codeSync class.
	aRefused := aKnownWithout
			submitOperation: #changeCodeSync
			with: GtLNoCodeSync new.
	self assert: aRefused isFailed.
	self
		assert: (aRefused summary includesSubstring: 'v1.1.721 is older than v1.2.0').
	self
		assert: (GtLWorkSessionDescriptor readFromDirectory: aKnownWithout directory) spec
				codeSync class
		equals: aBefore.
	^ aFailed
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> changeCodeSyncPageSaysWhatEachChoiceDoes [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 Change workbench code opens a page that lists each code sync with what it would do at the next start with the image''s code as the manager knows it, marks the current one, and changes it with Choose; a click on a row opens the image''s code, whose Code view says what a code version is'>
	| aWorkSession aPage aView anElement aScripter theTexts |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aPage := GtLCodeSyncPage workSession: aWorkSession.
	self
		assert: ((aPage codeSyncs select: [ :each | aPage isCurrent: each ])
				collect: [ :each | each class ])
		equals: {GtLPushWhenOlderCodeSync}.
	self
		assert: ((aPage nextStartTextOf: GtLNoCodeSync new)
				beginsWith: 'the image keeps its workbench code at code version').
	self
		assert: ((aPage nextStartTextOf: GtLPushCodeSync new)
				includesSubstring: 'at every start where the image''s differs').
	aView := aPage gtCodeSyncsFor: GtPhlowEmptyView new.
	self
		assert: (aView transformation
				transformedValueFrom: aPage codeSyncs first
				selection: #(1)) description
		equals: aWorkSession sessionImageCode description.
	self
		assert: (aWorkSession sessionImageCode gtFactsFor: GtPhlowEmptyView new)
				itemsProviderComputation value last value
		equals: GtLSessionImageCode codeVersionExplanation.
	anElement := aView asElementDo: [ :each | each ].
	aScripter := GtLWorkbenchScripterExamples new
			scripterOn: anElement
			model: aPage.
	theTexts := (aScripter element query // BrLabel) all
			collect: [ :each | each text asString ].
	self assert: (theTexts includes: 'Push when the image''s code is older (now)').
	GtLWorkbenchScripterExamples new click: #'choose-push' in: aScripter.
	self assert: aWorkSession spec codeSync class equals: GtLPushCodeSync.
	self assert: (aPage outcome beginsWith: 'Push the manager''s code').
	aScripter pulseUntilReady.
	theTexts := (aScripter element query // BrLabel) all
			collect: [ :each | each text asString ].
	self assert: (theTexts includes: 'Push the manager''s code (now)').
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> chosenCodeSyncWinsOverTheImageSourcesDefault [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the request''s choice, then the profile template''s, win over the image source''s default; an unknown choice is refused with the choices'>
	| aRequest aTemplated aWorkbench |
	aRequest := self releaseRequest: 'v1.2.3' firstRelease: 'v1.2.0'.
	self assert: (aRequest useCodeSyncChoice: #none) lastRefusal isNil.
	self assert: aRequest spec codeSync class equals: GtLNoCodeSync.
	aRequest useReleaseImage: 'v1.2.4'.
	self assert: aRequest codeSync class equals: GtLNoCodeSync.
	self
		assert: ((aRequest useCodeSyncChoice: #sometimes) lastRefusal text
				includesSubstring: 'pushWhenOlder').
	aWorkbench := self workbenchWithFirstRelease: 'v1.2.0'.
	(aWorkbench profileNamed: 'Fake installation + Claude in Terminal') template
		codeSync: GtLPushCodeSync new.
	aTemplated := (GtLWorkbenchExamples new requestIn: aWorkbench)
			useReleaseImage: 'v1.2.3';
			yourself.
	self assert: aTemplated codeSync class equals: GtLPushCodeSync.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> copyOfThisManagerImagePushesAndTheManagerWrites [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 agent-workbench/request-9.18 a copy of this manager image has the manager''s code version and defaults to pushing the manager''s code (its unsaved changes too), with the manager writing the agent folder'>
	| aRequest |
	aRequest := GtLWorkbenchExamples new
			requestIn: (self workbenchWithFirstRelease: 'v1.2.0').
	aRequest
		useCopyOfInstallation: FileLocator imageDirectory asFileReference fullName.
	self
		assert: aRequest sessionImageCode codeVersion
		equals: GtLStartupRun codeVersion.
	self assert: aRequest codeSync class equals: GtLPushCodeSync.
	self assert: aRequest agentConfigurationSource writesInTheSessionImage not.
	^ aRequest
]

{ #category : 'private' }
GtLWorkbenchCodeSyncExamples >> createWith: aCodeSyncChoice imageCode: aFakeRunClassOrNil [
	| aWorkbench aRequest |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench environment processRunner imageRunClass: aFakeRunClassOrNil.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest useCodeSyncChoice: aCodeSyncChoice.
	^ aWorkbench create: aRequest
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> defaultCodeSyncNeverDowngradesANewerImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 agent-workbench/request-9.18 by default, with the settings as they come, no image source downgrades the image''s workbench code: every source but a copy of this manager image pushes only when the image''s code is older; a release the manager knows nothing about is unknown, so keeping its own code is not refused; a Create of an image with newer workbench code keeps it'>
	| aWorkbench aRequest theDefaults anOperation aStatus |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	self assert: aWorkbench settings firstReleaseWithWorkbench isNil.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	theDefaults := {[ :each | each ].
			[ :each | each useReleaseImage: 'v1.9.0' ].
			[ :each | each useLocalBuild: 'v1.9.0' ].
			[ :each | each useExistingInstallation: '/elsewhere/gt' ].
			[ :each | each useCopyOfInstallation: '/elsewhere/gt' ]}
			collect: [ :aChoice | 
				aChoice value: aRequest.
				aRequest codeSync class ].
	self assert: theDefaults asSet asArray equals: {GtLPushWhenOlderCodeSync}.
	aRequest useReleaseImage: 'v1.9.0'.
	self assert: aRequest sessionImageCode isUnknown.
	aRequest useCodeSyncChoice: #none.
	self assert: (self problemTextsOf: aRequest from: 'Workbench code') isEmpty.
	aWorkbench environment processRunner
		imageRunClass: (GtLFakeVersionedImageRunClass version: GtLStartupRun codeVersion + 1).
	anOperation := aWorkbench
			create: (GtLWorkbenchExamples new requestIn: aWorkbench).
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (aWorkbench environment processRunner loadedPackageNames
				includes: GtLStartupRun package name asString) not.
	aStatus := anOperation workSession imageController readImageStatus.
	self assert: aStatus codeVersion equals: GtLStartupRun codeVersion + 1.
	self assert: aStatus codeDigest isNil.
	^ anOperation workSession
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> formExplainsTheCodeVersionInATooltip [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 in the Image section of the New session form, hovering Workbench code in the image shows a tooltip that says what the code version of the caption under the choices is'>
	| aRequest aScripter theTexts aTooltip |
	aRequest := GtLWorkbenchRequestFormExamples new request.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	self
		assert: ((aScripter element query // #codeSyncCaption) anyOne text asString
				beginsWith: 'the manager''s workbench code at code version '
						, GtLStartupRun codeVersion printString , ' ').
	theTexts := [ (aScripter space root query // BrEditor) all
			collect: [ :each | each text asString ] ].
	self
		assert: (theTexts value
				noneSatisfy: [ :each | each beginsWith: 'A code version numbers the workbench code' ]).
	aScripter
		mouseMoveOverStep: [ :aStep | 
			aStep
				label: 'Hover Workbench code in the image';
				id: #codeSyncTitle ].
	aScripter pulseUntilReady.
	aTooltip := theTexts value
			detect: [ :each | each beginsWith: 'A code version numbers the workbench code an image carries' ]
			ifNone: [ nil ].
	self assert: aTooltip notNil.
	self
		assert: (#('what the manager relies on in the image' 'It is raised when that changes, not at every change of the code' 'compares code versions')
				allSatisfy: [ :each | aTooltip includesSubstring: each ]).
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> gtShipsTheWorkbenchOnlyWhenItsOwnBaselinesLoadIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.7 GT ships the workbench when its root baseline, or a baseline that one names in turn, names the workbench''s baseline or one of its two packages; a workbench baseline loaded beside GT does not count, and without GT''s root baseline the answer is unknown'>
	| aListing aGt |
	aListing := [ :theBaselines | [ :aName | theBaselines at: aName ifAbsent: [ nil ] ] ].
	aGt := Dictionary new
			at: 'GToolkit' put: #('GToolkit-World' 'Gt4Llm2');
			at: 'Gt4Llm2' put: #('Gt4LlmCore' 'Gt4Llm-ACP');
			at: 'Gt4LlmWorkbench' put: #('Gt4Llm-Workbench-Session' 'Gt4Llm-Workbench');
			yourself.
	self
		assert: (GtLManagerGtBase
				gtShipsTheWorkbenchFrom: 'GToolkit'
				listing: (aListing value: aGt))
		equals: false.
	self
		assert: (GtLManagerGtBase
				gtShipsTheWorkbenchFrom: 'GToolkit'
				listing: (aListing
						value: (aGt copy
								at: 'GToolkit' put: #('GToolkit-World' 'Gt4Llm2' 'Gt4LlmWorkbench');
								yourself)))
		equals: true.
	self
		assert: (GtLManagerGtBase
				gtShipsTheWorkbenchFrom: 'GToolkit'
				listing: (aListing
						value: (aGt copy
								at: 'Gt4Llm2' put: #('Gt4LlmCore' 'Gt4Llm-ACP' 'Gt4Llm-Workbench');
								yourself)))
		equals: true.
	self
		assert: (GtLManagerGtBase
				gtShipsTheWorkbenchFrom: 'GToolkit'
				listing: (aListing
						value: (aGt copy
								at: 'Gt4Llm2' put: #('Gt4LlmCore' 'GToolkit');
								yourself)))
		equals: false.
	self
		assert: (GtLManagerGtBase
				gtShipsTheWorkbenchFrom: 'GToolkit'
				listing: (aListing
						value: (aGt copy
								removeKey: 'GToolkit';
								yourself)))
		equals: nil.
	^ aGt
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> hookRecordOfANewerImageIsReadLeniently [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a hook record with keys a newer image''s hooks add is read leniently: the event is consumed by the keys the agent kind knows'>
	| aWorkSession |
	aWorkSession := self newerSessionImageWorkSession.
	GtLWorkbenchExamples new
		writeHookRecord: 'stop'
		of: aWorkSession
		data: (Dictionary new
				at: 'hook_event_name' put: 'Stop';
				at: 'newerHookKey' put: 'ignored';
				yourself).
	aWorkSession workbench monitor tick.
	self assert: aWorkSession workbench layout registryDirectory files isEmpty.
	self assert: aWorkSession status agentState equals: #waitingForYou.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> imagesOwnCodeFailsTheStartOfAnImageWithout [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 where the manager cannot know the image''s code before the start, the startup script refuses the image''s own code in an image without workbench code: the start fails at once with the reason'>
	| anOperation |
	anOperation := self createWith: #none imageCode: nil.
	self assert: anOperation isFailed.
	self assert: (anOperation summary includesSubstring: 'Load the workbench code').
	self
		assert: (anOperation summary includesSubstring: GtLNoCodeSync new refusalText).
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> imagesOwnCodeIsRefusedForAReleaseWithoutTheWorkbench [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the image''s own code (none) is refused in validation, with the reason and how the manager knows it, for an image the manager knows to have no workbench code; push when older pushes there'>
	| aRequest theProblems |
	aRequest := self releaseRequest: 'v1.1.721' firstRelease: 'v1.2.0'.
	aRequest useCodeSyncChoice: #none.
	theProblems := self problemTextsOf: aRequest from: 'Workbench code'.
	self assert: theProblems size equals: 1.
	self
		assert: (theProblems first includesSubstring: 'v1.1.721 is older than v1.2.0').
	self assert: (theProblems first includesSubstring: 'push the manager''s code').
	self assert: (aRequest codeSyncOutcome beginsWith: 'refused').
	self
		assert: (aRequest codeSyncOutcome includesSubstring: 'v1.1.721 is older than v1.2.0').
	aRequest useCodeSyncChoice: #pushWhenOlder.
	self assert: (self problemTextsOf: aRequest from: 'Workbench code') isEmpty.
	self
		assert: (aRequest codeSyncOutcome
				includesSubstring: 'is pushed into an image with no workbench code').
	^ theProblems
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> keptCodeWithoutAWorkbenchPackageFailsTheStart [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 code the image keeps must have every workbench package of the bootstrap: the startup script fails at once with the missing names'>
	| aWorkbench anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench environment processRunner
		imageRunClass: (GtLFakeVersionedImageRunClass version: GtLStartupRun codeVersion);
		imagePackageNames: #().
	anOperation := aWorkbench
			create: (GtLWorkbenchExamples new requestIn: aWorkbench).
	self assert: anOperation isFailed.
	self
		assert: (anOperation summary
				includesSubstring: 'has no package Gt4Llm-Workbench-Session').
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> keptWorkbenchCodeStillLoadsAClientPackageTheImageLacks [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 keeping the image''s code is per package: on a release that carries the workbench of the manager''s version, the image keeps its workbench packages and the startup script loads only a client step''s package the image lacks'>
	| aWorkbench aRequest anOperation aRunner aStatus |
	aWorkbench := self workbenchWithFirstRelease: 'v1.2.0'.
	aRunner := aWorkbench environment processRunner.
	aRunner
		imageRunClass: (GtLFakeVersionedImageRunClass version: GtLStartupRun codeVersion).
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			useReleaseImage: 'v1.2.3';
			yourself.
	aRequest draftSpec
		bootstrapPackages: (aRequest draftSpec bootstrapPackages copyWith: 'Client-Startup').
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aRunner loadedPackageNames equals: #('Client-Startup').
	aStatus := anOperation workSession imageController readImageStatus.
	self assert: aStatus codeDigest isNil.
	self assert: aStatus codeVersion equals: GtLStartupRun codeVersion.
	^ anOperation workSession
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> managerKnowsTheGtItRunsOn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 agent-workbench/request-14.7 the manager reads the GT it runs on from the image: its release as a tag and whether GT''s own baselines load the workbench, unknown without BaselineOfGToolkit; the examples give these facts instead, and an unknown GT tells nothing of any release'>
	| aBase |
	aBase := GtLManagerGtBase current.
	self
		assert: (aBase version isNil
				or: [ (GtLReleaseImageSource versionNumbersOfTag: aBase version) notNil ]).
	self assert: (#(true false nil) includes: aBase shipsTheWorkbench).
	self
		assert: (GtLManagerGtBase unknown sessionImageCodeOfRelease: 'v1.0.0') isUnknown.
	self
		assert: ((GtLManagerGtBase version: 'v1.1.733' shipsTheWorkbench: false)
				sessionImageCodeOfRelease: 'v1.1.733') isKnownWithoutWorkbenchCode.
	^ aBase
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> managersGtTellsWhichReleasesCarryNoWorkbenchCode [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 with the setting First GT release with the workbench empty, a release that is not newer than the GT the manager runs on, whose baselines do not load the workbench (it was loaded on top), is known to carry no workbench code, and push when older pushes the manager''s code into it; a newer release, or any release when that GT ships the workbench, may carry code of its own, so the manager does not know'>
	| aWorkbench aRequest aWorkSession aDescriptor aNewer aShipping |
	aWorkbench := self workbenchWithFirstRelease: nil.
	aWorkbench environment
		managerGtBase: (GtLManagerGtBase version: 'v1.1.733' shipsTheWorkbench: false).
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			useReleaseImage: 'v1.1.721';
			yourself.
	self assert: aRequest sessionImageCode isKnownWithoutWorkbenchCode.
	self
		assert: (aRequest sessionImageCode origin
				includesSubstring: 'v1.1.721 is not newer than v1.1.733').
	self assert: aRequest codeSync class equals: GtLPushWhenOlderCodeSync.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	aDescriptor := (GtLAtomicFile
			on: (aWorkSession fileNamed: GtLWorkSessionDescriptor fileName)) readJson.
	self
		assert: (((aDescriptor at: 'spec') at: 'image') at: 'codeSync')
		equals: (OrderedDictionary with: 'type' -> 'pushWhenOlder').
	self
		assert: (aWorkbench environment processRunner loadedPackageNames
				includes: GtLStartupRun package name asString).
	aNewer := (GtLWorkbenchExamples new requestIn: aWorkbench)
			useReleaseImage: 'v1.2.0';
			yourself.
	self assert: aNewer sessionImageCode isUnknown.
	aWorkbench environment
		managerGtBase: (GtLManagerGtBase version: 'v1.2.5' shipsTheWorkbench: true).
	aShipping := (GtLWorkbenchExamples new requestIn: aWorkbench)
			useReleaseImage: 'v1.1.721';
			yourself.
	self assert: aShipping sessionImageCode isUnknown.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> newerCompatibleDescriptorStaysWritable [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a session.json of a newer format that says it is compatible with this format is no read-only work session: it reads without a problem, and the work session writes it back with its version and its newer keys, at the top and in the spec'>
	| aWorkSession aFile aDictionary aRow aWritten |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aFile := aWorkSession fileNamed: GtLWorkSessionDescriptor fileName.
	aDictionary := (GtLAtomicFile on: aFile) readJson.
	aDictionary
		at: 'formatVersion' put: GtLWorkSessionDescriptor currentFormatVersion + 1;
		at: 'compatibleFormat' put: GtLWorkSessionDescriptor currentFormatVersion;
		at: 'newerTopKey' put: 'kept'.
	((aDictionary at: 'spec') at: 'image') at: 'newerImageKey' put: 'kept'.
	(GtLAtomicFile on: aFile) writeJson: aDictionary.
	aWorkSession workbench refresh.
	aRow := aWorkSession workbench workSessionNamed: aWorkSession name.
	self assert: aRow problems isEmpty description: [ aRow problems printString ].
	self assert: aRow descriptor isReadOnly not.
	self assert: (aRow rename: 'Fix the parser again') isNil.
	aWritten := (GtLAtomicFile
			on: (aRow fileNamed: GtLWorkSessionDescriptor fileName)) readJson.
	self
		assert: (aWritten at: 'formatVersion')
		equals: GtLWorkSessionDescriptor currentFormatVersion + 1.
	self
		assert: (aWritten at: 'compatibleFormat')
		equals: GtLWorkSessionDescriptor currentFormatVersion.
	self assert: (aWritten at: 'title') equals: 'Fix the parser again'.
	self assert: (aWritten at: 'newerTopKey') equals: 'kept'.
	self
		assert: (((aWritten at: 'spec') at: 'image') at: 'newerImageKey')
		equals: 'kept'.
	^ aWritten
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> newerManifestThatIsNotCompatibleKeepsWhatTheImageWrote [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 an agent folder manifest of a newer format that does not say it is compatible is another writer''s: Delete touches nothing the newer image wrote, neither its files nor the manifest, and says why'>
	| aWorkSession aFolder aManifestFile aManifest anError |
	aWorkSession := self newerSessionImageWorkSession.
	aFolder := aWorkSession agentFolder.
	aManifestFile := aFolder directory / GtLImageAgentFolderRecord fileName.
	aManifest := (GtLAtomicFile on: aManifestFile) readJson.
	aManifest removeKey: 'compatibleFormat'.
	(GtLAtomicFile on: aManifestFile) writeJson: aManifest.
	anError := [ aFolder releaseImageRecordsOf: aWorkSession name.
		nil ] on: Error do: [ :each | each ].
	self
		assert: (anError messageText beginsWith: 'what the session image wrote is kept').
	self assert: (anError messageText includesSubstring: 'read-only').
	self assert: (aFolder directory / 'CLAUDE.md') exists.
	self
		assert: ((aFolder removeWorkbenchFilesFor: aWorkSession)
				anySatisfy: [ :each | each beginsWith: 'kept what the session images wrote' ]).
	self assert: (aFolder directory / 'CLAUDE.md') exists.
	self assert: aManifestFile exists.
	^ anError messageText
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> newerSessionImageWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a work session whose session image is a fake newer GT release, with newer workbench code of its own that it keeps, writes the agent folder and newer files for the manager: this manager runs it'>
	| aWorkbench aRequest anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench environment processRunner beNewerSessionImage.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest
		useCodeSyncChoice: #pushWhenOlder;
		useAgentConfigurationSourceChoice: #sessionImage.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: anOperation workSession status state
		equals: GtLWorkSessionState running.
	^ anOperation workSession
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> newerSessionImageWorksWithThisManager [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a fake newer session image keeps its newer code, writes a newer status and a newer agent folder manifest with additive keys only; this manager runs it: the status is read leniently, the contract says what is newer with one version per part, and the manifest, compatible, is written back by Delete with its version and newer keys'>
	| aWorkSession aStatus aCode aManifestFile aManifest theTouched |
	aWorkSession := self newerSessionImageWorkSession.
	aStatus := aWorkSession imageController readImageStatus.
	self assert: aStatus isReady.
	self assert: (aStatus problems first includesSubstring: 'read leniently').
	self assert: (aStatus asDictionary at: 'newerImageNote') equals: 'kept'.
	aCode := aWorkSession sessionImageCode.
	self assert: aCode codeVersion equals: GtLStartupRun codeVersion + 1.
	self assert: (aCode contract versionOf: 'code') equals: aCode codeVersion.
	self
		assert: ((aCode contract
				verdictOf: (GtLImageContract partNamed: 'status')
				against: GtLImageContract current) beginsWith: 'newer: ').
	self
		assert: (aCode contract
				verdictOf: (GtLImageContract partNamed: 'telemetry')
				against: GtLImageContract current)
		equals: 'ignored by this manager'.
	aManifestFile := aWorkSession agentFolder directory
			/ GtLImageAgentFolderRecord fileName.
	aManifest := (GtLAtomicFile on: aManifestFile) readJson.
	(aManifest at: 'records')
		at: 'another-session/claude'
		put: (OrderedDictionary
				with: 'files' -> (OrderedDictionary with: 'notes.md' -> 'a-digest')
				with: 'newerRecordKey' -> 'kept').
	(GtLAtomicFile on: aManifestFile) writeJson: aManifest.
	self
		assert: aWorkSession agentFolder imageManifest jsonFile read isCompatibleNewer.
	theTouched := aWorkSession agentFolder releaseImageRecordsOf: aWorkSession name.
	self assert: (theTouched includes: 'CLAUDE.md').
	aManifest := (GtLAtomicFile on: aManifestFile) readJson.
	self
		assert: (aManifest at: 'formatVersion')
		equals: GtLImageAgentFolderRecord jsonFormat version + 1.
	self assert: (aManifest at: 'newerImageNote') equals: 'kept'.
	self
		assert: (aManifest at: 'records') keys asArray
		equals: #('another-session/claude').
	self
		assert: (((aManifest at: 'records') at: 'another-session/claude') at: 'newerRecordKey')
		equals: 'kept'.
	^ aWorkSession
]

{ #category : 'private' }
GtLWorkbenchCodeSyncExamples >> problemTextsOf: aRequest from: aSource [
	^ (aRequest validate select: [ :each | each source = aSource ])
		collect: [ :each | each text ]
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> profileCanPinWhoWritesTheAgentFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.18 a profile can say who writes the agent folder, the manager too, over the image source''s default; the request''s own choice still wins'>
	| aWorkbench aProfile aRequest |
	aWorkbench := self workbenchWithFirstRelease: 'v1.2.0'.
	aProfile := aWorkbench profileNamed: 'Fake installation + Claude in Terminal'.
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			useReleaseImage: 'v1.2.3';
			yourself.
	self assert: aRequest agentConfigurationSource writesInTheSessionImage.
	aProfile agentConfigurationSource: GtLManagerAgentConfigurationSource new.
	self assert: aRequest agentConfigurationSource writesInTheSessionImage not.
	self assert: aRequest spec writesBuiltInConfigurationInTheImage not.
	aRequest useAgentConfigurationSourceChoice: #sessionImage.
	self assert: aRequest agentConfigurationSource writesInTheSessionImage.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> pushWhenOlderKeepsTheCodeOfANewerImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 a session image with newer workbench code of its own (a newer GT release) keeps it with push when older: its status says the newer version and no pushed digest, and the work session says so'>
	| anOperation aStatus aWorkSession |
	anOperation := self
			createWith: #pushWhenOlder
			imageCode: (GtLFakeVersionedImageRunClass version: GtLStartupRun codeVersion + 1).
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self
		assert: (aWorkSession workbench environment processRunner loadedPackageNames
				includes: GtLStartupRun package name asString) not.
	aStatus := aWorkSession imageController readImageStatus.
	self assert: aStatus codeVersion equals: GtLStartupRun codeVersion + 1.
	self assert: aStatus codeDigest isNil.
	self
		assert: (aWorkSession workbenchCodeText
				includesSubstring: 'workbench code at code version ' , (GtLStartupRun codeVersion + 1) printString
						, ' (').
	self assert: (aWorkSession workbenchCodeText includesSubstring: 'pushed') not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> pushWhenOlderPushesIntoAnOlderImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 push when older loads the manager''s code into an image with older workbench code, and its status then says the manager''s version and digest'>
	| anOperation aStatus |
	anOperation := self
			createWith: #pushWhenOlder
			imageCode: GtLFakeImageRunClass ownCode.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anOperation workSession workbench environment processRunner loadedPackageNames
				includes: GtLStartupRun package name asString).
	aStatus := anOperation workSession imageController readImageStatus.
	self assert: aStatus codeVersion equals: GtLStartupRun codeVersion.
	self assert: aStatus codeDigest notNil.
	^ aStatus
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> releaseNotKnownToCarryTheWorkbenchPushesWhenOlderAndTheManagerWrites [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 agent-workbench/request-9.18 a GT release older than the first release with the workbench, or any release while that setting is empty, pushes the manager''s code only when the image''s is older (an image without workbench code is), and the manager writes the agent folder; with the setting empty the manager does not know, so it says so'>
	| anOlder aNoSetting |
	anOlder := self releaseRequest: 'v1.1.721' firstRelease: 'v1.2.0'.
	aNoSetting := self releaseRequest: 'v1.2.3' firstRelease: nil.
	{anOlder.
		aNoSetting}
		do: [ :aRequest | 
			self assert: aRequest codeSync class equals: GtLPushWhenOlderCodeSync.
			self assert: aRequest agentConfigurationSource writesInTheSessionImage not.
			self assert: aRequest spec writesBuiltInConfigurationInTheImage not ].
	self assert: anOlder sessionImageCode isKnownWithoutWorkbenchCode.
	self
		assert: (anOlder sessionImageCode origin
				includesSubstring: 'v1.1.721 is older than v1.2.0').
	self assert: aNoSetting sessionImageCode isUnknown.
	self
		assert: (aNoSetting sessionImageCode origin
				includesSubstring: 'setting First GT release with the workbench is empty').
	^ anOlder
]

{ #category : 'private' }
GtLWorkbenchCodeSyncExamples >> releaseRequest: aTag firstRelease: aFirstTagOrNil [
	^ (GtLWorkbenchExamples new
		requestIn: (self workbenchWithFirstRelease: aFirstTagOrNil))
		useReleaseImage: aTag;
		yourself
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> releaseTagsCompareByTheirNumbers [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the manager knows whether a release carries the workbench from the settings'' first release with the workbench, comparing the tags by their numbers'>
	self assert: (GtLReleaseImageSource tag: 'v1.2.0' isAtLeast: 'v1.2.0').
	self assert: (GtLReleaseImageSource tag: 'v1.10.0' isAtLeast: 'v1.9.3').
	self assert: (GtLReleaseImageSource tag: 'v1.1.721' isAtLeast: 'v1.2.0') not.
	self assert: (GtLReleaseImageSource tag: 'v1.2' isAtLeast: 'v1.2.0').
	self assert: (GtLReleaseImageSource tag: 'nightly' isAtLeast: 'v1.2.0') isNil.
	^ GtLReleaseImageSource versionNumbersOfTag: 'v1.1.721'
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> releaseWithTheWorkbenchKeepsItsCodeAndWritesItsFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 agent-workbench/request-9.18 a GT release that carries the workbench (the settings say from which release on) defaults to pushing only when the image''s code is older, and its session image writes the agent folder'>
	| aRequest aSpec |
	aRequest := self releaseRequest: 'v1.2.3' firstRelease: 'v1.2.0'.
	self assert: aRequest sessionImageCode isKnownWithWorkbenchCode.
	self assert: aRequest codeSync class equals: GtLPushWhenOlderCodeSync.
	self assert: aRequest agentConfigurationSource writesInTheSessionImage.
	aSpec := aRequest spec.
	self assert: aSpec codeSync class equals: GtLPushWhenOlderCodeSync.
	self assert: aSpec writesBuiltInConfigurationInTheImage.
	self assert: (self problemTextsOf: aRequest from: 'Workbench code') isEmpty.
	self
		assert: (aRequest codeSyncOutcome
				includesSubstring: 'only when the image''s code is older').
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> startupScriptAsksTheCodeSync [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the startup script asks the code sync which bootstrap packages to load, through one block the fake runner evaluates from the written script, and it stays one statement'>
	| aWorkSession aScript |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession spec codeSync: GtLNoCodeSync new.
	aScript := (GtLStartupScript workSession: aWorkSession) write contents.
	self
		assert: (aScript
				includesSubstring: 'thePackagesToLoad := [ :theImagesRunClass :hasPackage |').
	self
		assert: (aScript
				includesSubstring: (GtLNoCodeSync new loadDecisionSourceWithDigest: 'unused')).
	self assert: (aScript includesSubstring: 'asPackageIfAbsent:').
	self assert: (RBParser parseExpression: aScript) isSequence not.
	^ aScript
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> unknownCodeSyncTypeIsAProblemWithItsReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 a code sync of a type no loaded class knows (from a newer manager or a client) is a problem with its reason: in the New session form''s validation and caption, and at a start, which fails at the startup script with the reason; nothing is pushed'>
	| aWorkbench anUnknown aRequest aWorkSession anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anUnknown := GtLStrategyTypes new
			strategyFrom: (OrderedDictionary with: 'type' -> 'future')
			role: #codeSync.
	self assert: anUnknown isResolved not.
	(aWorkbench profileNamed: 'Fake installation + Claude in Terminal') template
		codeSync: anUnknown.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self
		assert: (aRequest validate collect: [ :each | each text ])
		equals: #('Unknown codeSync type ''future''').
	self
		assert: aRequest codeSyncOutcome
		equals: 'Unknown codeSync type ''future'''.
	self
		assert: aRequest codeSyncSummaryText
		equals: 'Unknown codeSync type ''future'''.
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession spec codeSync: anUnknown.
	anOperation := aWorkSession startImage.
	self assert: anOperation isFailed.
	self
		assert: (anOperation summary
				includesSubstring: 'Write startup script: the code sync is not known: Unknown codeSync type ''future''').
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchCodeSyncExamples >> workbenchCodeIsAChoiceOfTheForm [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the Image section of the New session form chooses the workbench code: the image source''s default is active, the caption says what the choice will do with the image''s code and how the manager knows it, a click changes the request, and the section''s summary names a choice other than the image source''s default, push on a release too'>
	| aRequest aScripter aForm aCaption |
	aRequest := self releaseRequest: 'v1.2.3' firstRelease: 'v1.2.0'.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self
		assert: ((aScripter element query // #'code-sync' // BrToggle) all
				collect: [ :each | each id asSymbol ]) asArray
		equals: #(#'code-sync-push' #'code-sync-pushWhenOlder' #'code-sync-none').
	self
		assert: (aScripter element query // #'code-sync-pushWhenOlder') anyOne isActivated.
	aCaption := (aScripter element query // #codeSyncCaption) anyOne text asString.
	self
		assert: (aCaption includesSubstring: 'only when the image''s code is older').
	self assert: (aCaption includesSubstring: 'v1.2.3 is not older than v1.2.0').
	self assert: (aForm imageSummary includesSubstring: 'pushed') not.
	GtLWorkbenchRequestFormExamples new click: #'code-sync-none' in: aScripter.
	self assert: aRequest codeSync class equals: GtLNoCodeSync.
	self assert: (aScripter element query // #'code-sync-none') anyOne isActivated.
	self assert: (aForm imageSummary includesSubstring: 'the image''s own code').
	GtLWorkbenchRequestFormExamples new click: #'code-sync-push' in: aScripter.
	self
		assert: (aForm imageSummary includesSubstring: 'the manager''s code pushed').
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'private' }
GtLWorkbenchCodeSyncExamples >> workbenchWithFirstRelease: aTagOrNil [
	| aWorkbench |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings firstReleaseWithWorkbench: aTagOrNil.
	^ aWorkbench
]
