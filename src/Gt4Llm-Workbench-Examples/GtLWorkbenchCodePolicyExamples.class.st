"
I test the code policy of a work session ({{gtClass:GtLCodePolicy}}): whether an agent image takes the workbench image's code or keeps its own, and what follows from it.

The three policies are Take the workbench image's code ({{gtClass:GtLWorkbenchImageCodePolicy}}), Take it if newer ({{gtClass:GtLNewerCodePolicy}}) and Keep its own code ({{gtClass:GtLOwnCodePolicy}}). The startup script's code-policy block runs against fake images with no, older, equal or newer workbench code. The examples cover:
- each image source's default never downgrades an image's code, and the request's or the profile's choice wins over it ({{gtMethod:GtLWorkbenchCodePolicyExamples>>#defaultCodePolicyNeverDowngradesANewerImage}})
- the form shows the three choices and explains the code version in a tooltip
- Keep its own code is refused with its reason, before or at the start, for a release known to carry no workbench code, for own code below the oldest code version and for an image with no workbench code ({{gtMethod:GtLWorkbenchCodePolicyExamples>>#keepItsOwnCodeIsRefusedForAReleaseWithoutTheWorkbench}})
- an unknown policy type in the spec is a problem with its reason
- the workbench image knows the GT it runs on ({{gtClass:GtLWorkbenchImageGtBase}}), whether GT's own baselines ship the workbench, and compares release tags by their numbers
- the startup script asks the policy which packages to load and still parses with an apostrophe in a path, and kept code loads only the client packages the image lacks ({{gtMethod:GtLWorkbenchCodePolicyExamples>>#startupScriptAsksTheCodePolicy}})
- Change agent image code changes the policy of a stopped work session, and its page ({{gtClass:GtLCodePolicyPage}}) says what each choice does and shows a refused change ({{gtMethod:GtLWorkbenchCodePolicyExamples>>#changeCodePolicyOfAStoppedWorkSession}})
- a newer agent image works with this workbench image: its status, hook records and agent folder manifest are read leniently, and a compatible newer descriptor stays writable ({{gtMethod:GtLWorkbenchCodePolicyExamples>>#newerAgentImageWorksWithThisWorkbenchImage}})

{{gtExample:GtLWorkbenchCodePolicyExamples>>#aRefusedChangeOfCodePolicyShowsItsReason|codeExpanded=false|previewExpanded=true|previewHeight=250}}
"
Class {
	#name : 'GtLWorkbenchCodePolicyExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
}

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> aBaselineWhoseSpecCannotBeReadIsSkipped [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.7 a baseline of the image whose spec cannot be read is skipped: the other baselines GT names still answer whether GT ships the workbench, and the workbench image never fails on it'>
	| aBroken aListing |
	aBroken := GtLFakeBrokenBaseline new.
	self assert: (GtLWorkbenchImageGtBase namesListedBy: aBroken) isNil.
	aListing := [ :theBaselines | 
		[ :aName | 
		aName = 'Broken'
			ifTrue: [ GtLWorkbenchImageGtBase namesListedBy: aBroken ]
			ifFalse: [ theBaselines at: aName ifAbsent: [ nil ] ] ] ].
	self
		assert: (GtLWorkbenchImageGtBase
				gtShipsTheWorkbenchFrom: 'GToolkit'
				listing: (aListing
						value: (Dictionary new
								at: 'GToolkit' put: #('Broken' 'Gt4Llm2');
								at: 'Gt4Llm2' put: #('Gt4LlmCore' 'Gt4Llm-Workbench');
								yourself)))
		equals: true.
	self
		assert: (GtLWorkbenchImageGtBase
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
GtLWorkbenchCodePolicyExamples >> aLoadedWorkbenchBaselineAloneDoesNotMakeGtShipIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.7 the GT the workbench image runs on ships the workbench only by its own baselines: the workbench''s baseline loaded beside GT names the workbench packages, yet the walk from GT''s root baseline through the real baselines of the image never reaches it, so the workbench image''s GT does not ship the workbench'>
	| theAsked anAnswer |
	(GtLWorkbenchImageGtBase namesListedByBaselineOf: 'Gt4LlmWorkbench')
		ifNotNil: [ :theNames | 
			self
				assert: (theNames includesAll: #('Gt4Llm-Workbench-AgentImage' 'Gt4Llm-Workbench')) ].
	theAsked := OrderedCollection new.
	anAnswer := GtLWorkbenchImageGtBase
			gtShipsTheWorkbenchFrom: 'GToolkit'
			listing: [ :aName | 
				theAsked add: aName.
				GtLWorkbenchImageGtBase namesListedByBaselineOf: aName ].
	anAnswer
		ifNil: [ self assert: GtLWorkbenchImageGtBase current shipsTheWorkbench isNil.
			^ 'BaselineOfGToolkit is not loaded: whether GT ships the workbench is unknown' ].
	self assert: anAnswer equals: false.
	self assert: (theAsked includes: 'Gt4Llm2').
	self assert: (theAsked includes: 'Gt4LlmWorkbench') not.
	self assert: GtLWorkbenchImageGtBase current shipsTheWorkbench equals: false.
	^ theAsked
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> aRefusedChangeOfCodePolicyShowsItsReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.7 a change of the workbench code that the queue refuses (another operation runs) shows the refusal on the Code policy page instead of staying at changing'>
	| aWorkSession aPage anOperation |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aPage := GtLCodePolicyPage workSession: aWorkSession.
	aWorkSession environment scheduler: GtLSteppedScheduler new.
	self assert: aWorkSession startImage isPending.
	anOperation := aPage choose: GtLWorkbenchImageCodePolicy new.
	self assert: anOperation isRefused.
	self assert: aPage outcome equals: anOperation summary.
	self assert: aWorkSession spec codePolicy class equals: GtLNewerCodePolicy.
	^ aPage
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> agentImageCodeIsAChoiceOfTheForm [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the Image section of the New session form chooses the agent image code: the image source''s default is active, the caption says what the choice will do with the image''s code and how the workbench image knows it, a click changes the request, and the section''s summary names a choice other than the image source''s default, Take the workbench image''s code on a release too'>
	| aRequest aScripter aForm aCaption |
	aRequest := self releaseRequest: 'v1.2.3' firstRelease: 'v1.2.0'.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self
		assert: ((aScripter element query // #'code-policy' // BrToggle) all
				collect: [ :each | each id asSymbol ]) asArray
		equals: #(#'code-policy-workbenchImage' #'code-policy-newer' #'code-policy-own').
	self
		assert: (aScripter element query // #'code-policy-newer') anyOne isActivated.
	aCaption := (aScripter element query // #codePolicyCaption) anyOne text
			asString.
	self
		assert: (aCaption includesSubstring: 'only when the image''s code is older').
	self assert: (aCaption includesSubstring: 'v1.2.3 is not older than v1.2.0').
	self
		assert: (aForm imageSummary includesSubstring: 'the workbench image''s code') not.
	GtLWorkbenchRequestFormExamples new click: #'code-policy-own' in: aScripter.
	self assert: aRequest codePolicy class equals: GtLOwnCodePolicy.
	self assert: (aScripter element query // #'code-policy-own') anyOne isActivated.
	self assert: (aForm imageSummary includesSubstring: 'keeps its own code').
	GtLWorkbenchRequestFormExamples new
		click: #'code-policy-workbenchImage'
		in: aScripter.
	self
		assert: (aForm imageSummary includesSubstring: 'takes the workbench image''s code').
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> changeCodePolicyOfAStoppedWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the code policy of a stopped work session can be changed (Lifecycle: Change agent image code): the descriptor is written with it and the next start uses it, so a work session whose image cannot keep its own code is not lost; the change asks what Create asks'>
	| aFailed aChange aRefused aWorkbench aRequest aKnownWithout aBefore |
	aFailed := (self createWith: #own imageCode: nil) workSession.
	self assert: aFailed status state equals: GtLWorkSessionState stopped.
	self assert: (aFailed status allows: #changeCodePolicy).
	aChange := aFailed
			submitOperation: #changeCodePolicy
			with: GtLNewerCodePolicy new.
	self assert: aChange isDone description: [ aChange summary ].
	self
		assert: ((((GtLAtomicFile on: (aFailed fileNamed: GtLWorkSessionDescriptor fileName))
				readJson at: 'spec') at: 'image') at: 'codePolicy')
		equals: (OrderedDictionary with: 'type' -> 'newer').
	self assert: aFailed startImage isDone.
	self
		assert: (aFailed workbench environment host processes loadedPackageNames
				includes: GtLStartupRun package name asString).
	self
		assert: aFailed imageController readImageStatus codeVersion
		equals: GtLStartupRun codeVersion.
	aWorkbench := self workbenchWithFirstRelease: 'v1.2.0'.
	aWorkbench environment host processes imageBehavior: #failsLoadingTheCode.
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			useReleaseImage: 'v1.1.721';
			yourself.
	aKnownWithout := (aWorkbench create: aRequest) workSession.
	aBefore := aKnownWithout spec codePolicy class.
	aRefused := aKnownWithout
			submitOperation: #changeCodePolicy
			with: GtLOwnCodePolicy new.
	self assert: aRefused isFailed.
	self
		assert: (aRefused summary includesSubstring: 'v1.1.721 is older than v1.2.0').
	self
		assert: (GtLWorkSessionDescriptor readFromDirectory: aKnownWithout directory) spec
				codePolicy class
		equals: aBefore.
	^ aFailed
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> changeCodePolicyPageSaysWhatEachChoiceDoes [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 Change agent image code opens a page that lists each code policy with what it would do at the next start with the image''s code as the workbench image knows it, marks the current one, and changes it with Choose; a click on a row opens the image''s code, whose Code view says what a code version is'>
	| aWorkSession aPage aView anElement aScripter theTexts |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aPage := GtLCodePolicyPage workSession: aWorkSession.
	self
		assert: ((aPage codePolicies select: [ :each | aPage isCurrent: each ])
				collect: [ :each | each class ])
		equals: {GtLNewerCodePolicy}.
	self
		assert: ((aPage nextStartTextOf: GtLOwnCodePolicy new)
				beginsWith: 'keeps the image''s workbench code at code version').
	self
		assert: ((aPage nextStartTextOf: GtLWorkbenchImageCodePolicy new)
				beginsWith: 'loads at every start where the image''s code differs').
	self
		assert: (aPage codePolicies collect: [ :each | (aPage nextStartTextOf: each) first: 30 ])
				asSet size
		equals: 3.
	aView := aPage gtCodePoliciesFor: GtPhlowEmptyView new.
	self
		assert: (aView transformation
				transformedValueFrom: aPage codePolicies first
				selection: #(1)) description
		equals: aWorkSession agentImageCode description.
	self
		assert: (aWorkSession agentImageCode gtFactsFor: GtPhlowEmptyView new)
				itemsProviderComputation value last value
		equals: GtLAgentImageCode codeVersionExplanation.
	anElement := aView asElementDo: [ :each | each ].
	aScripter := GtLWorkbenchScripterExamples new
			scripterOn: anElement
			model: aPage.
	theTexts := (aScripter element query // BrLabel) all
			collect: [ :each | each text asString ].
	self assert: (theTexts includes: 'Take it if newer (now)').
	GtLWorkbenchScripterExamples new click: #'choose-workbenchImage' in: aScripter.
	self
		assert: aWorkSession spec codePolicy class
		equals: GtLWorkbenchImageCodePolicy.
	self assert: (aPage outcome beginsWith: 'Take the workbench image''s code').
	aScripter pulseUntilReady.
	theTexts := (aScripter element query // BrLabel) all
			collect: [ :each | each text asString ].
	self assert: (theTexts includes: 'Take the workbench image''s code (now)').
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> chosenCodePolicyWinsOverTheImageSourcesDefault [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the request''s choice, then the profile template''s, win over the image source''s default; an unknown choice is refused with the choices'>
	| aRequest aTemplated aWorkbench |
	aRequest := self releaseRequest: 'v1.2.3' firstRelease: 'v1.2.0'.
	self assert: (aRequest useCodePolicyChoice: #own) lastRefusal isNil.
	self assert: aRequest spec codePolicy class equals: GtLOwnCodePolicy.
	aRequest useReleaseImage: 'v1.2.4'.
	self assert: aRequest codePolicy class equals: GtLOwnCodePolicy.
	self
		assert: ((aRequest useCodePolicyChoice: #sometimes) lastRefusal text
				includesSubstring: 'newer').
	aWorkbench := self workbenchWithFirstRelease: 'v1.2.0'.
	(aWorkbench profileNamed: 'Fake installation + Claude in Terminal') template
		codePolicy: GtLWorkbenchImageCodePolicy new.
	aTemplated := (GtLWorkbenchExamples new requestIn: aWorkbench)
			useReleaseImage: 'v1.2.3';
			yourself.
	self assert: aTemplated codePolicy class equals: GtLWorkbenchImageCodePolicy.
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> copyOfThisWorkbenchImageTakesItsCode [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 agent-workbench/request-9.18 a copy of this workbench image has the workbench image''s code version and defaults to Take the workbench image''s code (its unsaved changes too); its agent image writes the agent folder, as every agent image does'>
	| aRequest |
	aRequest := GtLWorkbenchExamples new
			requestIn: (self workbenchWithFirstRelease: 'v1.2.0').
	aRequest
		useCopyOfInstallation: FileLocator imageDirectory asFileReference fullName.
	self
		assert: aRequest agentImageCode codeVersion
		equals: GtLStartupRun codeVersion.
	self assert: aRequest codePolicy class equals: GtLWorkbenchImageCodePolicy.
	self
		assert: (aRequest spec startupSteps
				anySatisfy: [ :each | each writesBuiltInConfiguration ]).
	^ aRequest
]

{ #category : 'private' }
GtLWorkbenchCodePolicyExamples >> createWith: aCodePolicyChoice imageCode: aFakeRunClassOrNil [
	| aWorkbench aRequest |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench environment host processes imageRunClass: aFakeRunClassOrNil.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest useCodePolicyChoice: aCodePolicyChoice.
	^ aWorkbench create: aRequest
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> defaultCodePolicyNeverDowngradesANewerImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 agent-workbench/request-9.18 by default, with the settings as they come, no image source downgrades the image''s workbench code: every source but a copy of this workbench image takes the workbench image''s code only when the image''s code is older; a release the workbench image knows nothing about is unknown, so keeping its own code is not refused; a Create of an image with newer workbench code keeps it'>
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
				aRequest codePolicy class ].
	self assert: theDefaults asSet asArray equals: {GtLNewerCodePolicy}.
	aRequest useReleaseImage: 'v1.9.0'.
	self assert: aRequest agentImageCode isUnknown.
	aRequest useCodePolicyChoice: #own.
	self assert: (self problemTextsOf: aRequest from: 'Agent image code') isEmpty.
	aWorkbench environment host processes
		imageRunClass: (GtLFakeVersionedImageRunClass version: GtLStartupRun codeVersion + 1).
	anOperation := aWorkbench
			create: (GtLWorkbenchExamples new requestIn: aWorkbench).
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (aWorkbench environment host processes loadedPackageNames
				includes: GtLStartupRun package name asString) not.
	aStatus := anOperation workSession imageController readImageStatus.
	self assert: aStatus codeVersion equals: GtLStartupRun codeVersion + 1.
	self assert: aStatus codeDigest isNil.
	^ anOperation workSession
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> formExplainsTheCodeVersionInATooltip [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 in the Image section of the New session form, hovering Agent image code shows a tooltip that says what the code version of the caption under the choices is'>
	| aRequest aScripter theTexts aTooltip |
	aRequest := GtLWorkbenchRequestFormExamples new request.
	aScripter := GtLWorkbenchRequestFormExamples new scripterOnFormOf: aRequest.
	self
		assert: ((aScripter element query // #codePolicyCaption) anyOne text asString
				includesSubstring: 'the workbench image''s code at code version '
						, GtLStartupRun codeVersion printString).
	theTexts := [ (aScripter space root query // BrEditor) all
			collect: [ :each | each text asString ] ].
	self
		assert: (theTexts value
				noneSatisfy: [ :each | each beginsWith: 'A code version numbers the workbench code' ]).
	aScripter
		mouseMoveOverStep: [ :aStep | 
			aStep
				label: 'Hover Agent image code';
				id: #codePolicyTitle ].
	aScripter pulseUntilReady.
	aTooltip := theTexts value
			detect: [ :each | each beginsWith: 'A code version numbers the workbench code an image carries' ]
			ifNone: [ nil ].
	self assert: aTooltip notNil.
	self
		assert: (#('what the workbench image relies on in the image' 'It is raised when that changes, not at every change of the code' 'compares code versions')
				allSatisfy: [ :each | aTooltip includesSubstring: each ]).
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> formShowsAgentImageCodeOnTwoLines [
	"The three choices of Agent image code sit on two lines wherever the pane holds the first two side by side: those two on the first line, Keep its own code on the second. In a narrower pane they flow onto one more line instead of leaving one out of sight."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the Image section of the New session form shows the field Agent image code with its three choices, Take the workbench image''s code, Take it if newer and Keep its own code, on two lines of the pane'>
	| aScripter theToggles theBounds aBox |
	#(1100 1600 2400)
		do: [ :aWidth | 
			aScripter := BlScripter new
					extent: aWidth @ 3200;
					element: (GtPager
							createWrappedOn: (GtInspectorTool forObject: GtLWorkbenchRequestFormExamples new request));
					yourself.
			aScripter pulseUntilReady.
			(aScripter element query // GtLWorkSessionRequestElement) anyOne
				expandAllSections.
			aScripter pulseUntilReady.
			self
				assert: (aScripter element query // #codePolicyTitle) anyOne text asString
				equals: 'Agent image code'.
			theToggles := (aScripter element query // #'code-policy' // BrToggle) all.
			self
				assert: (theToggles collect: [ :each | each label asString ]) asArray
				equals: #('Take the workbench image''s code' 'Take it if newer' 'Keep its own code').
			aBox := (aScripter element query // #'code-policy') anyOne bounds inSpace
					asRectangle.
			theBounds := (theToggles collect: [ :each | each bounds inSpace asRectangle ])
					asArray.
			self
				assert: (theBounds allSatisfy: [ :each | each left < aBox right ])
				description: [ aWidth printString , ' px: a choice is out of sight in ' , aBox printString ].
			self
				assert: theBounds third top > theBounds second top
				description: [ aWidth printString , ' px: Keep its own code is not on a line of its own' ].
			theBounds first width + theBounds second width <= aBox width
				ifTrue: [ self
						assert: theBounds first top = theBounds second top
						description: [ aWidth printString , ' px: the first two choices are not on one line' ] ].
			GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter ].
	^ aScripter
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> gtShipsTheWorkbenchOnlyWhenItsOwnBaselinesLoadIt [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-14.7 GT ships the workbench when its root baseline, or a baseline that one names in turn, names the workbench''s baseline or one of its packages; a workbench baseline loaded beside GT does not count, and without GT''s root baseline the answer is unknown'>
	| aListing aGt |
	aListing := [ :theBaselines | [ :aName | theBaselines at: aName ifAbsent: [ nil ] ] ].
	aGt := Dictionary new
			at: 'GToolkit' put: #('GToolkit-World' 'Gt4Llm2');
			at: 'Gt4Llm2' put: #('Gt4LlmCore' 'Gt4Llm-ACP');
			at: 'Gt4LlmWorkbench' put: #('Gt4Llm-Workbench-AgentImage' 'Gt4Llm-Workbench');
			yourself.
	self
		assert: (GtLWorkbenchImageGtBase
				gtShipsTheWorkbenchFrom: 'GToolkit'
				listing: (aListing value: aGt))
		equals: false.
	self
		assert: (GtLWorkbenchImageGtBase
				gtShipsTheWorkbenchFrom: 'GToolkit'
				listing: (aListing
						value: (aGt copy
								at: 'GToolkit' put: #('GToolkit-World' 'Gt4Llm2' 'Gt4LlmWorkbench');
								yourself)))
		equals: true.
	self
		assert: (GtLWorkbenchImageGtBase
				gtShipsTheWorkbenchFrom: 'GToolkit'
				listing: (aListing
						value: (aGt copy
								at: 'Gt4Llm2' put: #('Gt4LlmCore' 'Gt4Llm-ACP' 'Gt4Llm-Workbench');
								yourself)))
		equals: true.
	self
		assert: (GtLWorkbenchImageGtBase
				gtShipsTheWorkbenchFrom: 'GToolkit'
				listing: (aListing
						value: (aGt copy
								at: 'Gt4Llm2' put: #('Gt4LlmCore' 'Gt4Llm-ACP' 'Gt4Llm-Host');
								yourself)))
		equals: true.
	self
		assert: (GtLWorkbenchImageGtBase
				gtShipsTheWorkbenchFrom: 'GToolkit'
				listing: (aListing
						value: (aGt copy
								at: 'Gt4Llm2' put: #('Gt4LlmCore' 'GToolkit');
								yourself)))
		equals: false.
	self
		assert: (GtLWorkbenchImageGtBase
				gtShipsTheWorkbenchFrom: 'GToolkit'
				listing: (aListing
						value: (aGt copy
								removeKey: 'GToolkit';
								yourself)))
		equals: nil.
	^ aGt
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> hookRecordOfANewerImageIsReadLeniently [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a hook record with keys a newer image''s hooks add is read leniently: the event is consumed by the keys the agent kind knows'>
	| aWorkSession |
	aWorkSession := self newerAgentImageWorkSession.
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
GtLWorkbenchCodePolicyExamples >> keepItsOwnCodeIsRefusedForAReleaseWithoutTheWorkbench [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 Keep its own code (own) is refused in validation, with the reason and how the workbench image knows it, for an image the workbench image knows to have no workbench code; take it if newer loads the workbench image''s code there'>
	| aRequest theProblems |
	aRequest := self releaseRequest: 'v1.1.721' firstRelease: 'v1.2.0'.
	aRequest useCodePolicyChoice: #own.
	theProblems := self problemTextsOf: aRequest from: 'Agent image code'.
	self assert: theProblems size equals: 1.
	self
		assert: (theProblems first includesSubstring: 'v1.1.721 is older than v1.2.0').
	self
		assert: (theProblems first
				beginsWith: 'Keep its own code needs workbench code in the agent image, and it has none: choose Take the workbench image''s code or Take it if newer (').
	self assert: (theProblems first occurrencesOf: $() equals: 1.
	self assert: aRequest codePolicyOutcome equals: 'refused: ' , theProblems first.
	self
		assert: (aRequest codePolicyOutcome includesSubstring: 'v1.1.721 is older than v1.2.0').
	aRequest useCodePolicyChoice: #newer.
	self assert: (self problemTextsOf: aRequest from: 'Agent image code') isEmpty.
	self
		assert: (aRequest codePolicyOutcome
				includesSubstring: ' into an image with no workbench code').
	^ theProblems
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> keptCodeOfTheOldestOwnVersionLoadsOnlyTheClientPackagesItLacks [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 agent-workbench/request-1.13 kept code is checked only by its code version, not for workbench packages: an image at the oldest code version it may keep, without the export''s workbench packages, starts under Keep its own code, and the startup script loads only the client package it lacks'>
	| aWorkbench aProcessService aRequest anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aProcessService := aWorkbench environment host processes.
	aProcessService
		imageRunClass: (GtLFakeVersionedImageRunClass version: GtLOwnCodePolicy oldestOwnCodeVersion);
		imagePackageNames: #().
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest useCodePolicyChoice: #own.
	aRequest draftSpec clientPackages: #('Client-Startup').
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aProcessService loadedPackageNames equals: #('Client-Startup').
	^ anOperation workSession
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> keptWorkbenchCodeStillLoadsAClientPackageTheImageLacks [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 keeping the image''s code is per package: on a release that carries the workbench of the workbench image''s version, the image keeps its workbench packages and the startup script loads only a client step''s package the image lacks'>
	| aWorkbench aRequest anOperation aProcessService aStatus |
	aWorkbench := self workbenchWithFirstRelease: 'v1.2.0'.
	aProcessService := aWorkbench environment host processes.
	aProcessService
		imageRunClass: (GtLFakeVersionedImageRunClass version: GtLStartupRun codeVersion).
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			useReleaseImage: 'v1.2.3';
			yourself.
	aRequest draftSpec clientPackages: #('Client-Startup').
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	self assert: aProcessService loadedPackageNames equals: #('Client-Startup').
	aStatus := anOperation workSession imageController readImageStatus.
	self assert: aStatus codeDigest isNil.
	self assert: aStatus codeVersion equals: GtLStartupRun codeVersion.
	^ anOperation workSession
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> newerAgentImageWorkSession [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a work session whose agent image is a fake newer GT release, with newer workbench code of its own that it keeps, writes the agent folder and newer files for the workbench image: this workbench image runs it'>
	| aWorkbench aRequest anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench environment host processes beNewerAgentImage.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	aRequest useCodePolicyChoice: #newer.
	anOperation := aWorkbench create: aRequest.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: anOperation workSession status state
		equals: GtLWorkSessionState running.
	^ anOperation workSession
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> newerAgentImageWorksWithThisWorkbenchImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 a fake newer agent image keeps its newer code, writes a newer status and a newer agent folder manifest with additive keys only; this workbench image runs it: the status is read leniently, the contract says what is newer with one version per part, and the manifest, compatible, is written back by Delete with its version and newer keys'>
	| aWorkSession aStatus aCode aManifestFile aManifest theTouched |
	aWorkSession := self newerAgentImageWorkSession.
	aStatus := aWorkSession imageController readImageStatus.
	self assert: aStatus isReady.
	self assert: (aStatus problems first includesSubstring: 'read leniently').
	self assert: (aStatus asDictionary at: 'newerImageNote') equals: 'kept'.
	aCode := aWorkSession agentImageCode.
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
		equals: 'ignored by this workbench image'.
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

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> newerCompatibleDescriptorStaysWritable [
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
GtLWorkbenchCodePolicyExamples >> newerManifestThatIsNotCompatibleKeepsWhatTheImageWrote [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.10 an agent folder manifest of a newer format that does not say it is compatible is another writer''s: Delete touches nothing the newer image wrote, neither its files nor the manifest, and says why'>
	| aWorkSession aFolder aManifestFile aManifest anError |
	aWorkSession := self newerAgentImageWorkSession.
	aFolder := aWorkSession agentFolder.
	aManifestFile := aFolder directory / GtLImageAgentFolderRecord fileName.
	aManifest := (GtLAtomicFile on: aManifestFile) readJson.
	aManifest removeKey: 'compatibleFormat'.
	(GtLAtomicFile on: aManifestFile) writeJson: aManifest.
	anError := [ aFolder releaseImageRecordsOf: aWorkSession name.
		nil ] on: Error do: [ :each | each ].
	self
		assert: (anError messageText beginsWith: 'what the agent image wrote is kept').
	self assert: (anError messageText includesSubstring: 'read-only').
	self assert: (aFolder directory / 'CLAUDE.md') exists.
	self
		assert: ((aFolder removeWorkbenchFilesFor: aWorkSession)
				anySatisfy: [ :each | each beginsWith: 'kept what the agent images wrote' ]).
	self assert: (aFolder directory / 'CLAUDE.md') exists.
	self assert: aManifestFile exists.
	^ anError messageText
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> newerPolicyKeepsTheCodeOfANewerImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 an agent image with newer workbench code of its own (a newer GT release) keeps it with take it if newer: its status says the newer version and no loaded digest, and the work session says so'>
	| anOperation aStatus aWorkSession |
	anOperation := self
			createWith: #newer
			imageCode: (GtLFakeVersionedImageRunClass version: GtLStartupRun codeVersion + 1).
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self
		assert: (aWorkSession workbench environment host processes loadedPackageNames
				includes: GtLStartupRun package name asString) not.
	aStatus := aWorkSession imageController readImageStatus.
	self assert: aStatus codeVersion equals: GtLStartupRun codeVersion + 1.
	self assert: aStatus codeDigest isNil.
	self
		assert: (aWorkSession agentImageCodeText
				includesSubstring: 'workbench code at code version ' , (GtLStartupRun codeVersion + 1) printString
						, ' (').
	self
		assert: (aWorkSession agentImageCodeText includesSubstring: 'loaded from') not.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> newerPolicyLoadsIntoAnOlderImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 take it if newer loads the workbench image''s code into an image with older workbench code, and its status then says the workbench image''s version and digest'>
	| anOperation aStatus |
	anOperation := self
			createWith: #newer
			imageCode: GtLFakeImageRunClass ownCode.
	self assert: anOperation isDone description: [ anOperation summary ].
	self
		assert: (anOperation workSession workbench environment host processes loadedPackageNames
				includes: GtLStartupRun package name asString).
	aStatus := anOperation workSession imageController readImageStatus.
	self assert: aStatus codeVersion equals: GtLStartupRun codeVersion.
	self assert: aStatus codeDigest notNil.
	^ aStatus
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> ownCodeBelowVersionFiveIsRefusedWithItsVersion [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 Keep its own code refuses workbench code below code version 5, also code an earlier workbench image loaded, and the code of version 4, whose identities read in local time: the start fails with a text that names the image''s code version and the two other choices, and the workbench image says the same text before the start when it knows that version'>
	| theRows |
	theRows := {GtLFakeImageRunClass ownCode
				-> ((GtLAgentImageCode version: 0 origin: 'its status')
						-> '0, from before code versions').
			(GtLFakeVersionedImageRunClass version: 3)
				-> ((GtLAgentImageCode version: 3 origin: 'its status') -> '3').
			(GtLFakeVersionedImageRunClass
				version: 3
				loadedWithDigest: 'an-earlier-workbench-images-digest')
				-> (((GtLAgentImageCode version: 3 origin: 'its status')
						codeDigest: 'an-earlier-workbench-images-digest';
						yourself) -> '3').
			(GtLFakeVersionedImageRunClass version: 4)
				-> ((GtLAgentImageCode version: 4 origin: 'its status') -> '4')}.
	^ theRows
		collect: [ :aRow | 
			| anOperation aText |
			aText := 'Keep its own code needs code version 5 or above, and the agent image has code version '
					, aRow value value
					, ': choose Take the workbench image''s code or Take it if newer'.
			anOperation := self createWith: #own imageCode: aRow key.
			self assert: anOperation isFailed.
			self
				assert: (anOperation summary includesSubstring: aText)
				description: [ anOperation summary ].
			self
				assert: (GtLOwnCodePolicy new problemsWith: aRow value key)
				equals: {aText , ' (its status)'}.
			anOperation ]
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> ownCodeWithoutWorkbenchCodeIsRefusedWithThatReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 Keep its own code refuses an agent image without workbench code: where the workbench image cannot know the image''s code before the start, the startup script fails the start at once with that reason and the two other choices; the workbench image says the same text when it knows'>
	| anOperation aText |
	anOperation := self createWith: #own imageCode: nil.
	aText := 'Keep its own code needs workbench code in the agent image, and it has none: choose Take the workbench image''s code or Take it if newer'.
	self assert: anOperation isFailed.
	self assert: (anOperation summary includesSubstring: 'Load the workbench code').
	self assert: (anOperation summary includesSubstring: aText).
	self
		assert: (GtLOwnCodePolicy new
				problemsWith: (GtLAgentImageCode none: 'a release from before the workbench'))
		equals: {aText , ' (a release from before the workbench)'}.
	^ anOperation
]

{ #category : 'private' }
GtLWorkbenchCodePolicyExamples >> problemTextsOf: aRequest from: aSource [
	^ (aRequest validate select: [ :each | each source = aSource ])
		collect: [ :each | each text ]
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> releaseNotKnownToCarryTheWorkbenchTakesItIfNewer [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 agent-workbench/request-9.18 a GT release older than the first release with the workbench, or any release while that setting is empty, loads the workbench image''s code only when the image''s is older (an image without workbench code is), and its agent image writes the agent folder with that code; with the setting empty the workbench image does not know, so it says so'>
	| anOlder aNoSetting |
	anOlder := self releaseRequest: 'v1.1.721' firstRelease: 'v1.2.0'.
	aNoSetting := self releaseRequest: 'v1.2.3' firstRelease: nil.
	{anOlder.
		aNoSetting}
		do: [ :aRequest | 
			self assert: aRequest codePolicy class equals: GtLNewerCodePolicy.
			self
				assert: (aRequest spec startupSteps
						anySatisfy: [ :each | each writesBuiltInConfiguration ]) ].
	self assert: anOlder agentImageCode isKnownWithoutWorkbenchCode.
	self
		assert: (anOlder agentImageCode origin
				includesSubstring: 'v1.1.721 is older than v1.2.0').
	self assert: aNoSetting agentImageCode isUnknown.
	self
		assert: (aNoSetting agentImageCode origin
				includesSubstring: 'setting First GT release with the workbench is empty').
	^ anOlder
]

{ #category : 'private' }
GtLWorkbenchCodePolicyExamples >> releaseRequest: aTag firstRelease: aFirstTagOrNil [
	^ (GtLWorkbenchExamples new
		requestIn: (self workbenchWithFirstRelease: aFirstTagOrNil))
		useReleaseImage: aTag;
		yourself
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> releaseTagsCompareByTheirNumbers [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the workbench image knows whether a release carries the workbench from the settings'' first release with the workbench, comparing the tags by their numbers'>
	self assert: (GtLReleaseImageSource tag: 'v1.2.0' isAtLeast: 'v1.2.0').
	self assert: (GtLReleaseImageSource tag: 'v1.10.0' isAtLeast: 'v1.9.3').
	self assert: (GtLReleaseImageSource tag: 'v1.1.721' isAtLeast: 'v1.2.0') not.
	self assert: (GtLReleaseImageSource tag: 'v1.2' isAtLeast: 'v1.2.0').
	self assert: (GtLReleaseImageSource tag: 'nightly' isAtLeast: 'v1.2.0') isNil.
	^ GtLReleaseImageSource versionNumbersOfTag: 'v1.1.721'
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> releaseWithTheWorkbenchKeepsItsCodeAndWritesItsFolder [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 agent-workbench/request-9.18 a GT release that carries the workbench (the settings say from which release on) defaults to Take it if newer, which loads only when the image''s code is older, or of the same version loaded from a workbench image with another digest, and its agent image writes the agent folder'>
	| aRequest aSpec |
	aRequest := self releaseRequest: 'v1.2.3' firstRelease: 'v1.2.0'.
	self assert: aRequest agentImageCode isKnownWithWorkbenchCode.
	self assert: aRequest codePolicy class equals: GtLNewerCodePolicy.
	aSpec := aRequest spec.
	self assert: aSpec codePolicy class equals: GtLNewerCodePolicy.
	self
		assert: (aSpec startupSteps anySatisfy: [ :each | each writesBuiltInConfiguration ]).
	self assert: (self problemTextsOf: aRequest from: 'Agent image code') isEmpty.
	self
		assert: (aRequest codePolicyOutcome
				includesSubstring: 'only when the image''s code is older').
	self
		assert: (aRequest codePolicyOutcome
				includesSubstring: 'of the same version loaded from a workbench image with another digest')
		description: [ aRequest codePolicyOutcome ].
	^ aRequest
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> startupScriptAsksTheCodePolicy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 the startup script asks the code policy which bootstrap packages to load, through one block the fake processes service evaluates from the written script, and it stays one statement'>
	| aWorkSession aScript |
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession spec codePolicy: GtLOwnCodePolicy new.
	aScript := (GtLStartupScript workSession: aWorkSession) write contents.
	self
		assert: (aScript
				includesSubstring: 'thePackagesToLoad := [ :theImagesRunClass :hasPackage |').
	self
		assert: (aScript
				includesSubstring: (GtLOwnCodePolicy new loadDecisionSourceWithDigest: 'unused')).
	self assert: (aScript includesSubstring: 'asPackageIfAbsent:').
	self assert: (RBParser parseExpression: aScript) isSequence not.
	^ aScript
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> startupScriptParsesWithAnApostropheInThePath [
	<gtExample>
	<gtLRequirement: 'agent-workbench/rule-20 the startup script holds the paths of the work session as Smalltalk literals: under a root whose path has an apostrophe the script still parses, and each of its three path literals is the exact path'>
	| aWorkbench anOperation aWorkSession aScript thePaths |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbenchAt: 'it''s workbench'.
	anOperation := aWorkbench
			create: ((GtLWorkbenchExamples new requestIn: aWorkbench)
					useNoAgent;
					yourself).
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	aScript := (aWorkSession fileNamed: 'startup.st') contents.
	thePaths := ((RBParser parseExpression: aScript) allChildren
			select: [ :each | 
				each isLiteralNode
					and: [ each value isString and: [ each value includesSubstring: 'it''s workbench' ] ] ]
			thenCollect: [ :each | each value ]) asSet.
	self
		assert: (thePaths
				includes: (aWorkSession fileNamed: GtLWorkSessionDescriptor fileName) fullName).
	self
		assert: (thePaths includes: (aWorkSession fileNamed: GtLImageStatus fileName) fullName).
	self assert: thePaths size equals: 3.
	self
		assert: (thePaths
				allSatisfy: [ :each | (aWorkbench layout root fileSystem referenceTo: each) exists ]).
	^ aScript
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> unknownCodePolicyTypeIsAProblemWithItsReason [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 a code policy of a type no loaded class knows (from a newer workbench image or a client) is a problem with its reason: in the New session form''s validation and caption, and at a start, which fails at the startup script with the reason; nothing is loaded'>
	| aWorkbench anUnknown aRequest aWorkSession anOperation |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	anUnknown := GtLRecordTypes new
			recordFrom: (OrderedDictionary with: 'type' -> 'future')
			role: #codePolicy.
	self assert: anUnknown isResolved not.
	(aWorkbench profileNamed: 'Fake installation + Claude in Terminal') template
		codePolicy: anUnknown.
	aRequest := GtLWorkbenchExamples new requestIn: aWorkbench.
	self
		assert: (aRequest validate collect: [ :each | each text ])
		equals: #('Unknown codePolicy type ''future''').
	self
		assert: aRequest codePolicyOutcome
		equals: 'Unknown codePolicy type ''future'''.
	self
		assert: aRequest codePolicySummaryText
		equals: 'Unknown codePolicy type ''future'''.
	aWorkSession := GtLWorkbenchExamples new stoppedWorkSession.
	aWorkSession spec codePolicy: anUnknown.
	anOperation := aWorkSession startImage.
	self assert: anOperation isFailed.
	self
		assert: (anOperation summary
				includesSubstring: 'Write startup script: the code policy is not known: Unknown codePolicy type ''future''').
	^ anOperation
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> workbenchImageCodeReplacesNewerCode [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 Take the workbench image''s code loads the workbench image''s code also over newer workbench code of the image''s own: a downgrade, which Take it if newer never does'>
	| anOperation aWorkSession aStatus |
	anOperation := self
			createWith: #workbenchImage
			imageCode: (GtLFakeVersionedImageRunClass version: GtLStartupRun codeVersion + 1).
	self assert: anOperation isDone description: [ anOperation summary ].
	aWorkSession := anOperation workSession.
	self
		assert: (aWorkSession workbench environment host processes loadedPackageNames
				includes: GtLStartupRun package name asString).
	aStatus := aWorkSession imageController readImageStatus.
	self assert: aStatus codeVersion equals: GtLStartupRun codeVersion.
	self assert: aStatus codeDigest notNil.
	self
		assert: (GtLWorkbenchImageCodePolicy new
				outcomeFor: (GtLAgentImageCode version: GtLStartupRun codeVersion + 1 origin: 'its status'))
		equals: 'replaces the image''s newer code with the workbench image''s code at code version '
				, GtLStartupRun codeVersion printString
				, ', a downgrade; the image has workbench code at code version '
				, (GtLStartupRun codeVersion + 1) printString , ' (its status)'.
	^ aWorkSession
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> workbenchImageKnowsTheGtItRunsOn [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 agent-workbench/request-14.7 the workbench image reads the GT it runs on from the image: its release as a tag and whether GT''s own baselines load the workbench, unknown without BaselineOfGToolkit; the examples give these facts instead, and an unknown GT tells nothing of any release'>
	| aBase |
	aBase := GtLWorkbenchImageGtBase current.
	self
		assert: (aBase version isNil
				or: [ (GtLReleaseImageSource versionNumbersOfTag: aBase version) notNil ]).
	self assert: (#(true false nil) includes: aBase shipsTheWorkbench).
	self
		assert: (GtLWorkbenchImageGtBase unknown agentImageCodeOfRelease: 'v1.0.0') isUnknown.
	self
		assert: ((GtLWorkbenchImageGtBase version: 'v1.1.733' shipsTheWorkbench: false)
				agentImageCodeOfRelease: 'v1.1.733') isKnownWithoutWorkbenchCode.
	^ aBase
]

{ #category : 'examples' }
GtLWorkbenchCodePolicyExamples >> workbenchImagesGtTellsWhichReleasesCarryNoWorkbenchCode [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 with the setting First GT release with the workbench empty, a release that is not newer than the GT the workbench image runs on, whose baselines do not load the workbench (it was loaded on top), is known to carry no workbench code, and take it if newer loads the workbench image''s code into it; a newer release, or any release when that GT ships the workbench, may carry code of its own, so the workbench image does not know'>
	| aWorkbench aRequest aWorkSession aDescriptor aNewer aShipping |
	aWorkbench := self workbenchWithFirstRelease: nil.
	aWorkbench environment
		workbenchImageGtBase: (GtLWorkbenchImageGtBase version: 'v1.1.733' shipsTheWorkbench: false).
	aRequest := (GtLWorkbenchExamples new requestIn: aWorkbench)
			useReleaseImage: 'v1.1.721';
			yourself.
	self assert: aRequest agentImageCode isKnownWithoutWorkbenchCode.
	self
		assert: (aRequest agentImageCode origin
				includesSubstring: 'v1.1.721 is not newer than v1.1.733').
	self assert: aRequest codePolicy class equals: GtLNewerCodePolicy.
	aWorkSession := (aWorkbench create: aRequest) workSession.
	aDescriptor := (GtLAtomicFile
			on: (aWorkSession fileNamed: GtLWorkSessionDescriptor fileName)) readJson.
	self
		assert: (((aDescriptor at: 'spec') at: 'image') at: 'codePolicy')
		equals: (OrderedDictionary with: 'type' -> 'newer').
	self
		assert: (aWorkbench environment host processes loadedPackageNames
				includes: GtLStartupRun package name asString).
	aNewer := (GtLWorkbenchExamples new requestIn: aWorkbench)
			useReleaseImage: 'v1.2.0';
			yourself.
	self assert: aNewer agentImageCode isUnknown.
	aWorkbench environment
		workbenchImageGtBase: (GtLWorkbenchImageGtBase version: 'v1.2.5' shipsTheWorkbench: true).
	aShipping := (GtLWorkbenchExamples new requestIn: aWorkbench)
			useReleaseImage: 'v1.1.721';
			yourself.
	self assert: aShipping agentImageCode isUnknown.
	^ aWorkSession
]

{ #category : 'private' }
GtLWorkbenchCodePolicyExamples >> workbenchWithFirstRelease: aTagOrNil [
	| aWorkbench |
	aWorkbench := GtLWorkbenchExamples new memoryWorkbench.
	aWorkbench settings firstReleaseWithWorkbench: aTagOrNil.
	^ aWorkbench
]
