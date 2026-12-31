"
I test how the New session form ({{gtClass:GtLWorkSessionRequestElement}}) and its request take the GT release, without a network.

- The form starts the look-up and never waits for it; a release that arrives while it is open shows at once, and disturbs no text being typed ({{gtMethod:GtLNewSessionReleaseExamples>>#aNewReleaseArrivesInTheOpenForm}}, {{gtMethod:GtLNewSessionReleaseExamples>>#textBeingTypedIsNotDisturbed}}, {{gtMethod:GtLNewSessionReleaseExamples>>#anEmptiedReleaseBoxIsNotRefilled}}).
- The form shows the rule that gives the release and where its tag comes from, and lets the user switch ({{gtMethod:GtLNewSessionReleaseExamples>>#theReleaseChoicesInTheForm}}); a typed tag shows as one at once and stays ({{gtMethod:GtLNewSessionReleaseExamples>>#typingATagShowsItsRuleAtOnce}}, {{gtMethod:GtLNewSessionReleaseExamples>>#aTypedTagStays}}); Fixed tag with no release known asks for one ({{gtMethod:GtLNewSessionReleaseExamples>>#aFixedTagWithNoReleaseKnownStartsEmpty}}); a changed rule is listed and the profile gives its own back ({{gtMethod:GtLNewSessionReleaseExamples>>#aChangedReleaseIsListedAndTheProfileGivesItBack}}).
- A kept draft shows the release its rule gives now; a created work session, a closed form and a failed look-up keep their tag ({{gtMethod:GtLNewSessionReleaseExamples>>#aFailedLookUpKeepsTheTagAndSaysWhy}}).
- A created request stays created when the look-up ends ({{gtMethod:GtLNewSessionReleaseExamples>>#aCreatedRequestStaysCreatedWhenALookUpEnds}}); a look-up that runs is said to run, once ({{gtMethod:GtLNewSessionReleaseExamples>>#aRunningLookUpSaysSoOnce}}); the box is marked when it holds the tag of a rule ({{gtMethod:GtLNewSessionReleaseExamples>>#theBoxSaysWhenItHoldsTheTagOfARule}}).
- Only a workbench that may create work sessions looks anything up ({{gtMethod:GtLNewSessionReleaseExamples>>#onlyAWorkbenchThatMayCreateLooksUp}}).

The fixtures hold a look-up back until the example ends it ({{gtMethod:GtLNewSessionReleaseExamples>>#workbenchWaitingFor:}}, {{gtMethod:GtLNewSessionReleaseExamples>>#endTheLookUpOf:in:}}).
"
Class {
	#name : 'GtLNewSessionReleaseExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-UI',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'UI'
}

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> aChangedReleaseIsListedAndTheProfileGivesItBack [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 agent-workbench/request-15.8 a release rule other than the profile''s is listed as changed since the profile; choosing the profile again, as its entry says, gives its rule back'>
	| aWorkbench aRequest aScripter aForm anIndex |
	aWorkbench := self releases workbenchOnRelease: 'v1.1.796'.
	aRequest := aWorkbench newRequest.
	aScripter := self forms scripterOnFormOf: aRequest.
	aForm := self formIn: aScripter.
	self forms click: #'releaseChoice-workbenchImage' in: aScripter.
	self
		assert: aRequest changesFromProfile
		equals: #('GT release: this workbench image''s').
	self
		assert: aRequest profileChangesText
		equals: 'Starting point · changed: GT release: this workbench image''s · choose it again to start from it'.
	anIndex := aWorkbench profiles indexOf: aRequest profile.
	self forms click: ('profile-' , anIndex printString) asSymbol in: aScripter.
	self assert: aRequest draftSpec imageSource choice followsTheSetting.
	self assert: aRequest changesFromProfile isEmpty.
	self assert: aForm imageField releaseChoice equals: #setting.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> aClosedFormIsNotUpdated [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a New session form that was closed is not updated when the look-up it started ends; its draft follows the release found, and so does the next form'>
	| aWorkbench aDraft aScripter aForm |
	aWorkbench := self workbenchWaitingFor: 'v1.1.797'.
	aDraft := aWorkbench newSessionDraft.
	aScripter := self forms scripterOnFormOf: aDraft.
	aForm := self formIn: aScripter.
	aForm removeFromParent.
	aScripter pulseUntilReady.
	self endTheLookUpOf: aWorkbench in: aScripter.
	self assert: aForm imageField imageText equals: 'v1.1.796'.
	self assert: aDraft spec imageSource tag equals: 'v1.1.797'.
	aScripter := self forms scripterOnFormOf: aWorkbench newSessionDraft.
	self assert: (self formIn: aScripter) imageField imageText equals: 'v1.1.797'.
	^ aScripter
]

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> aCreatedRequestStaysCreatedWhenALookUpEnds [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a request handed to Create is not created again by an update of the form, such as the end of the look-up of the latest release: Create stays off until the user edits the request'>
	| aWorkbench aRequest aScripter aForm |
	aWorkbench := self workbenchWaitingFor: 'v1.1.797'.
	aRequest := aWorkbench newRequest.
	aRequest prompt: 'Run the parser tests'.
	aScripter := self forms scripterOnFormOf: aRequest.
	aForm := self formIn: aScripter.
	self assert: aForm isCreateEnabled.
	self forms click: #create in: aScripter.
	self assert: aForm isCreateEnabled not.
	self endTheLookUpOf: aWorkbench in: aScripter.
	self assert: aForm imageField imageText equals: 'v1.1.797'.
	self assert: aForm isCreateEnabled not.
	self assert: aWorkbench workSessions size equals: 1.
	self forms click: #'releaseChoice-latest' in: aScripter.
	self assert: aForm isCreateEnabled.
	^ aScripter
]

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> aCreatedWorkSessionKeepsItsRelease [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a release found after Create changes nothing of the work session created: its spec names the tag taken at Create'>
	| aWorkbench aRequest aScripter aWorkSession |
	aWorkbench := self workbenchWaitingFor: 'v1.1.797'.
	aRequest := aWorkbench newRequest.
	aRequest prompt: 'Run the parser tests'.
	aScripter := self forms scripterOnFormOf: aRequest.
	self forms click: #create in: aScripter.
	aWorkSession := aWorkbench workSessions anyOne.
	aWorkbench system scheduler runPending.
	aScripter pulseUntilReady.
	self assert: aWorkbench system latestGtRelease tag equals: 'v1.1.797'.
	self assert: aWorkSession spec imageSource tag equals: 'v1.1.796'.
	self assert: aWorkSession spec imageSource origin equals: #workbenchImage.
	self assert: aWorkbench newRequest spec imageSource tag equals: 'v1.1.797'.
	^ aWorkSession
]

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> aFailedLookUpKeepsTheTagAndSaysWhy [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a look-up that fails, or finds the release already offered, leaves the tag of the open New session form and of its plan as it is; the form says where the tag comes from now'>
	^ {''.
		self lookUps pageOf: 'v1.1.796'}
		collect: [ :aUrl | 
			| aWorkbench aScripter aForm theProfiles |
			aWorkbench := self workbenchWaitingFor: 'v1.1.797'.
			self lookUps lead: aWorkbench system to: aUrl.
			aScripter := self forms scripterOnFormOf: aWorkbench newRequest.
			aForm := self formIn: aScripter.
			theProfiles := aForm shownProfiles.
			self endTheLookUpOf: aWorkbench in: aScripter.
			self
				assert: aWorkbench system latestGtRelease failure isNil
				equals: aUrl notEmpty.
			self assert: aForm shownProfiles equals: theProfiles.
			self
				assert: aForm previewed workSession spec imageSource tag
				equals: 'v1.1.796'.
			self assert: aForm imageField imageText equals: 'v1.1.796'.
			self
				assert: (aForm imageField releaseCaptionText
						includesSubstring: (aUrl isEmpty
								ifTrue: [ 'the latest GT release is not known (the page of the latest release leads to no release tag' ]
								ifFalse: [ 'the latest release on GitHub' ])).
			aScripter ]
]

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> aFixedTagWithNoReleaseKnownStartsEmpty [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 Fixed tag while no GT release is known starts with an empty box that asks for a tag; Create waits for one, and no tag is called malformed before one is typed'>
	| aWorkbench aScripter aForm |
	aWorkbench := self releases workbenchOnRelease: nil.
	aWorkbench system scheduler: GtLDeferringScheduler new.
	aScripter := self forms scripterOnFormOf: aWorkbench newRequest.
	aForm := self formIn: aScripter.
	self forms click: #'releaseChoice-tag' in: aScripter.
	self assert: aForm imageField releaseChoice equals: #tag.
	self assert: aForm imageField imageText equals: ''.
	self
		assert: aForm imageField releaseCaptionText
		equals: 'no tag yet: name a release tag of the shape v1.2.3, not older than '
				, GtLReleaseImageSource oldestSupportedTag.
	self
		assert: (aForm request validate collect: [ :each | each asString ]) asArray
		equals: #('GT release: no tag yet: name a release tag of the shape v1.2.3').
	self assert: aForm isCreateEnabled not.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> aKeptDraftIsShownUpToDate [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 agent-workbench/request-4.14 a New session draft kept while its form was closed is shown again on the release found meanwhile, with its profile highlighted and its edits kept'>
	| aWorkbench aDraft aScripter aForm |
	aWorkbench := self releases workbenchOnRelease: 'v1.1.796'.
	aDraft := aWorkbench newSessionDraft.
	aDraft useWindowChoice: #headless.
	self releases publish: 'v1.1.797' for: aWorkbench.
	aScripter := self forms scripterOnFormOf: aWorkbench newSessionDraft.
	aForm := self formIn: aScripter.
	self assert: aForm request == aDraft.
	self assertForm: aForm offersTheProfilesOf: aWorkbench.
	self assert: aForm imageField imageText equals: 'v1.1.797'.
	self assert: aForm imageField windowChoice equals: #headless.
	self assert: aDraft spec vmMode equals: #headless.
	self assert: aDraft spec imageSource tag equals: 'v1.1.797'.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> aNewReleaseArrivesInTheOpenForm [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 showing the New session form looks up the latest GT release without waiting for it; when it arrives the open form shows its tag, the profiles offered now with the request''s one highlighted, and the plan Create will run'>
	| aWorkbench aRequest aScripter aForm |
	aWorkbench := self workbenchWaitingFor: 'v1.1.797'.
	aRequest := aWorkbench newRequest.
	self assert: aWorkbench system latestGtRelease isRefreshing not.
	aScripter := self forms scripterOnFormOf: aRequest.
	aForm := self formIn: aScripter.
	self assert: aWorkbench system latestGtRelease isRefreshing.
	self assert: (self lookUps lookUpsOf: aWorkbench system) equals: 0.
	self assert: aForm imageField imageText equals: 'v1.1.796'.
	self assertForm: aForm offersTheProfilesOf: aWorkbench.
	self endTheLookUpOf: aWorkbench in: aScripter.
	self assert: (self lookUps lookUpsOf: aWorkbench system) equals: 1.
	self assert: aForm imageField imageText equals: 'v1.1.797'.
	self assertForm: aForm offersTheProfilesOf: aWorkbench.
	self
		assert: aForm previewed workSession spec imageSource tag
		equals: 'v1.1.797'.
	self assert: aForm isCreateEnabled.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> aRunningLookUpSaysSoOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 while the latest GT release is being looked up, the form says so once, in the release''s caption, and the request''s note and source say the new image gets this workbench image''s release'>
	| aWorkbench aRequest aScripter aForm theNote |
	aWorkbench := self workbenchWaitingFor: 'v1.1.797'.
	aRequest := aWorkbench newRequest.
	aScripter := self forms scripterOnFormOf: aRequest.
	aForm := self formIn: aScripter.
	self assert: aWorkbench system latestGtRelease isRefreshing.
	theNote := 'the latest GT release is not known (being looked up): the new image gets v1.1.796, this workbench image''s release'.
	self assert: (aRequest notes includes: theNote).
	self
		assert: aForm imageField releaseCaptionText
		equals: 'v1.1.796: the latest GT release is not known (being looked up), so this workbench image''s release (follows the workbench setting: latest)'.
	self
		assert: (aForm noteTexts
				anySatisfy: [ :each | each includesSubstring: 'the latest GT release is not known' ])
				not.
	self
		assert: aRequest resolvedImageSource label
		equals: 'GT release v1.1.796 (this workbench image''s: the latest is not known)'.
	self endTheLookUpOf: aWorkbench in: aScripter.
	^ aScripter
]

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> aTypedTagStays [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a release tag typed in the New session form stays when a newer release arrives, also when it is the very tag that was offered'>
	^ #('5' '6')
		collect: [ :aLastDigit | 
			| aWorkbench aScripter aForm |
			aWorkbench := self workbenchWaitingFor: 'v1.1.797'.
			aScripter := self forms scripterOnFormOf: aWorkbench newRequest.
			aForm := self formIn: aScripter.
			self forms click: #imageValue in: aScripter.
			self forms pressKey: BlKeyboardKey end in: aScripter.
			self forms pressKey: BlKeyboardKey backspace in: aScripter.
			aScripter
				typeStep: [ :s | 
					s
						label: 'Type the last digit';
						text: aLastDigit ].
			aScripter pulseUntilReady.
			self assert: aForm imageField imageText equals: 'v1.1.79' , aLastDigit.
			self endTheLookUpOf: aWorkbench in: aScripter.
			self assert: aForm imageField imageText equals: 'v1.1.79' , aLastDigit.
			self
				assert: aForm request spec imageSource tag
				equals: 'v1.1.79' , aLastDigit.
			self assertForm: aForm offersTheProfilesOf: aWorkbench.
			aScripter ]
]

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> anEmptiedImageBoxIsNotRefilled [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a release that arrives while the user has emptied the box of the image source they chose, to type another value, leaves the box empty'>
	| aWorkbench aScripter aForm |
	aWorkbench := self workbenchWaitingFor: 'v1.1.797'.
	aScripter := self forms scripterOnFormOf: aWorkbench newRequest.
	aForm := self formIn: aScripter.
	self forms click: #localBuild in: aScripter.
	self forms click: #imageValue in: aScripter.
	self forms pressKey: BlKeyboardKey end in: aScripter.
	aForm imageField imageText size
		timesRepeat: [ self forms pressKey: BlKeyboardKey backspace in: aScripter ].
	self assert: aForm imageField imageText equals: ''.
	self endTheLookUpOf: aWorkbench in: aScripter.
	self assert: aForm imageField imageText equals: ''.
	self assert: aForm request spec imageSource formChoice equals: #localBuild.
	self assertForm: aForm offersTheProfilesOf: aWorkbench.
	^ aScripter
]

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> anEmptiedReleaseBoxIsNotRefilled [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a release that arrives while the user has emptied the release box, to type another tag, leaves the box empty; meanwhile the request follows the workbench setting'>
	| aWorkbench aScripter aForm |
	aWorkbench := self workbenchWaitingFor: 'v1.1.797'.
	aScripter := self forms scripterOnFormOf: aWorkbench newRequest.
	aForm := self formIn: aScripter.
	self forms click: #imageValue in: aScripter.
	self forms pressKey: BlKeyboardKey end in: aScripter.
	aForm imageField imageText size
		timesRepeat: [ self forms pressKey: BlKeyboardKey backspace in: aScripter ].
	self assert: aForm imageField imageText equals: ''.
	self endTheLookUpOf: aWorkbench in: aScripter.
	self assert: aForm imageField imageText equals: ''.
	self assert: aForm request draftSpec imageSource choice followsTheSetting.
	self assert: aForm request spec imageSource tag equals: 'v1.1.797'.
	^ aScripter
]

{ #category : 'fixtures' }
GtLNewSessionReleaseExamples >> assertForm: aForm offersTheProfilesOf: aWorkbench [
	"Its column holds the very profiles the workbench offers, and only the request's is highlighted."

	| theItems |
	self assert: aForm shownProfiles asArray equals: aWorkbench profiles asArray.
	self assert: (aWorkbench profiles identityIncludes: aForm request profile).
	theItems := (aForm query // #profileColumn) anyOne children asArray allButFirst.
	self
		assert: ((1 to: theItems size)
				select: [ :i | (theItems at: i) background paint color isTransparent not ])
				asArray
		equals: {aForm shownProfiles asArray identityIndexOf: aForm request profile}
]

{ #category : 'fixtures' }
GtLNewSessionReleaseExamples >> endTheLookUpOf: aWorkbench in: aScripter [
	self assert: aWorkbench system latestGtRelease isRefreshing.
	aWorkbench system scheduler runPending.
	self assert: aWorkbench system latestGtRelease isRefreshing not.
	aScripter pulseUntilReady
]

{ #category : 'fixtures' }
GtLNewSessionReleaseExamples >> formIn: aScripter [
	^ (aScripter element query // GtLWorkSessionRequestElement) anyOne
]

{ #category : 'fixtures' }
GtLNewSessionReleaseExamples >> forms [
	^ GtLWorkbenchRequestFormExamples new
]

{ #category : 'fixtures' }
GtLNewSessionReleaseExamples >> lookUps [
	^ GtLLatestGtReleaseExamples new
]

{ #category : 'fixtures' }
GtLNewSessionReleaseExamples >> lookUpsOfAFormWith: aVariables after: aPreparation [
	"How often a form asks GitHub on a workbench whose enablement, in an image with aVariables as its environment, aPreparation set up. An activated workbench is stopped at the end."

	| aWorkbench anEnablement |
	aWorkbench := self workbenchWaitingFor: 'v1.1.797'.
	anEnablement := (GtLWorkbenchEnablementExamples new
			enablementOf: aWorkbench
			homes: #())
			environmentVariables: aVariables;
			yourself.
	^ [ aPreparation value: anEnablement value: aWorkbench.
	GtLWorkbenchActivation
		useEnablement: anEnablement
		during: [ GtLWorkSessionRequestElement new request: aWorkbench newRequest ].
	aWorkbench system scheduler runPending.
	self lookUps lookUpsOf: aWorkbench system ]
		ensure: [ aWorkbench monitor stop.
			aWorkbench lease release ]
]

{ #category : 'examples - look-ups' }
GtLNewSessionReleaseExamples >> onlyAWorkbenchThatMayCreateLooksUp [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-10.5 agent-workbench/request-1.11 the New session form of an enabled workbench looks up the latest GT release; that of a workbench that is disabled, enabled only from the next start, or refuses Create, and any form in an agent image, runs no look-up; an example that gives its system the answer runs the same in an agent image'>
	| noVariables agentImageVariables theCounts |
	noVariables := Dictionary new.
	agentImageVariables := {GtLWorkSessionDescriptor markerVariable
				-> '/no-such-work-session/session.json'} asDictionary.
	theCounts := OrderedDictionary new.
	theCounts
		at: 'enabled'
		put: (self
				lookUpsOfAFormWith: noVariables
				after: [ :anEnablement :aWorkbench | anEnablement enable ]).
	theCounts
		at: 'disabled'
		put: (self lookUpsOfAFormWith: noVariables after: [ :anEnablement :aWorkbench |  ]).
	theCounts
		at: 'enabled from the next start'
		put: (self
				lookUpsOfAFormWith: noVariables
				after: [ :anEnablement :aWorkbench | anEnablement enableAtNextStart ]).
	theCounts
		at: 'refuses Create'
		put: (self
				lookUpsOfAFormWith: noVariables
				after: [ :anEnablement :aWorkbench | 
					anEnablement enable.
					aWorkbench beginDeactivation.
					self assert: aWorkbench createRefusal notNil ]).
	theCounts
		at: 'agent image'
		put: (self
				lookUpsOfAFormWith: agentImageVariables
				after: [ :anEnablement :aWorkbench | 
					aWorkbench system managesSessions: nil.
					anEnablement enable ]).
	theCounts
		at: 'example in an agent image'
		put: (self
				lookUpsOfAFormWith: agentImageVariables
				after: [ :anEnablement :aWorkbench | anEnablement enable ]).
	self assert: theCounts values asArray equals: #(1 0 0 0 0 1).
	^ theCounts
]

{ #category : 'fixtures' }
GtLNewSessionReleaseExamples >> releases [
	^ GtLReleaseChoiceExamples new
]

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> textBeingTypedIsNotDisturbed [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a release that arrives while the user types in the New session form takes neither the text, the focus nor the cursor of the box being typed in'>
	| aWorkbench aScripter aForm aTitle aPort |
	aWorkbench := self workbenchWaitingFor: 'v1.1.797'.
	aScripter := self forms scripterOnFormOf: aWorkbench newRequest.
	aForm := self formIn: aScripter.
	self forms
		type: 'half'
		into: #controlPort
		in: aScripter.
	self forms
		type: 'Fix parser'
		into: #title
		in: aScripter.
	7 timesRepeat: [ self forms pressKey: BlKeyboardKey arrowLeft in: aScripter ].
	aTitle := (aForm query // #title) anyOne.
	aPort := (aForm query // #controlPort) anyOne.
	self assert: aTitle isFocused.
	self endTheLookUpOf: aWorkbench in: aScripter.
	self assert: aForm imageField imageText equals: 'v1.1.797'.
	self assert: (aForm query // #title) anyOne == aTitle.
	self assert: aTitle isFocused.
	aScripter
		typeStep: [ :s | 
			s
				label: 'Type on where the cursor is';
				text: ' the' ].
	aScripter pulseUntilReady.
	self assert: aTitle text asString equals: 'Fix the parser'.
	self assert: aForm request title equals: 'Fix the parser'.
	self assert: aPort text asString equals: 'half'.
	^ aScripter
]

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> theBoxSaysWhenItHoldsTheTagOfARule [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 the header of the release choices names the choice; under a rule the box is marked as holding the tag the rule gives now, under Fixed tag it is the tag'>
	| aWorkbench aScripter aForm theHints |
	aWorkbench := self releases workbenchOnRelease: 'v1.1.796'.
	self releases publish: 'v1.1.797' for: aWorkbench.
	aScripter := self forms scripterOnFormOf: aWorkbench newRequest.
	aForm := self formIn: aScripter.
	self
		assert: aForm imageField imageCaptionText
		equals: 'GT release: Which release'.
	theHints := #(#'releaseChoice-setting' #'releaseChoice-latest' #'releaseChoice-workbenchImage' #'releaseChoice-tag')
			collect: [ :anId | 
				self forms click: anId in: aScripter.
				aForm imageField releaseBoxHintText ].
	self assert: (theHints first: 3) asSet size equals: 1.
	self assert: (theHints first includesSubstring: 'the tag this rule gives now').
	self assert: theHints last isEmpty.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - request' }
GtLNewSessionReleaseExamples >> theOtherEditsStayAndTheReleaseFollows [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a request takes the new release and keeps every other edit; a window, a port, an agent image code or a platform the user chose does not hold the release back'>
	| aWorkbench aRequest |
	aWorkbench := self releases workbenchOnRelease: 'v1.1.796'.
	aRequest := aWorkbench newRequest.
	aRequest
		title: 'Parser fix';
		prompt: 'Make the parser examples green.';
		folderName: 'parser-fix';
		useWindowChoice: #headless;
		port: 8455 forService: 'control';
		useCodePolicyChoice: #own;
		claudeModel: 'opus'.
	aRequest draftSpec imageSource releasePlatform: 'Linux-x86_64'.
	self releases publish: 'v1.1.797' for: aWorkbench.
	self assert: aRequest spec imageSource tag equals: 'v1.1.797'.
	self assert: aRequest spec imageSource releasePlatform equals: 'Linux-x86_64'.
	aRequest useWorkbenchImageRelease.
	self assert: aRequest spec imageSource releasePlatform equals: 'Linux-x86_64'.
	self assert: aRequest title equals: 'Parser fix'.
	self assert: aRequest prompt equals: 'Make the parser examples green.'.
	self assert: aRequest folderName equals: 'parser-fix'.
	self assert: aRequest windowChoice key equals: #headless.
	self assert: (aRequest explicitPortForService: 'control') equals: 8455.
	self assert: aRequest codePolicy formChoice equals: #own.
	self assert: aRequest spec agentKind settings model equals: 'opus'.
	^ aRequest
]

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> theReleaseChoicesInTheForm [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 the New session form shows which rule gives the GT release (the workbench setting''s, the latest, this workbench image''s or a fixed tag), the tag it gives now and where it comes from, and lets the user switch; Fixed tag keeps the tag shown, known as accepted, in the caption and the spec'>
	| aWorkbench aScripter aForm theShown |
	aWorkbench := self releases workbenchOnRelease: 'v1.1.796'.
	self releases publish: 'v1.1.797' for: aWorkbench.
	aScripter := self forms scripterOnFormOf: aWorkbench newRequest.
	aForm := self formIn: aScripter.
	theShown := OrderedCollection new.
	theShown
		add: {aForm imageField releaseChoice.
				aForm imageField imageText.
				aForm imageField releaseCaptionText}.
	#(#'releaseChoice-workbenchImage' #'releaseChoice-tag' #'releaseChoice-latest' #'releaseChoice-setting')
		do: [ :anId | 
			self forms click: anId in: aScripter.
			theShown
				add: {aForm imageField releaseChoice.
						aForm imageField imageText.
						aForm imageField releaseCaptionText} ].
	self
		assert: (theShown collect: [ :each | each first ]) asArray
		equals: #(#setting #workbenchImage #tag #latest #setting).
	self
		assert: (theShown collect: [ :each | each second ]) asArray
		equals: #('v1.1.797' 'v1.1.796' 'v1.1.796' 'v1.1.797' 'v1.1.797').
	self
		assert: (theShown first third
				beginsWith: 'v1.1.797: the latest release on GitHub, looked up ').
	self
		assert: (theShown first third endsWith: '(follows the workbench setting: latest)').
	self
		assert: theShown second third
		equals: 'v1.1.796: this workbench image''s release'.
	self
		assert: theShown third third
		equals: 'v1.1.796: a fixed tag, the one shown when Fixed tag was chosen'.
	self
		assert: (theShown fourth third
				beginsWith: 'v1.1.797: the latest release on GitHub, looked up ').
	self assert: aForm request draftSpec imageSource choice followsTheSetting.
	self forms click: #'releaseChoice-tag' in: aScripter.
	self assert: aForm request spec imageSource origin equals: #accepted.
	self assert: aForm request spec imageSource tag equals: 'v1.1.797'.
	self assert: aForm isCreateEnabled.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> typingATagShowsItsRuleAtOnce [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a release tag typed in the New session form shows at once as a fixed tag, typed; an emptied box follows the workbench setting and says which tag that gives now'>
	| aWorkbench aScripter aForm theShown |
	aWorkbench := self releases workbenchOnRelease: 'v1.1.796'.
	self releases publish: 'v1.1.797' for: aWorkbench.
	aScripter := self forms scripterOnFormOf: aWorkbench newRequest.
	aForm := self formIn: aScripter.
	self forms click: #'releaseChoice-latest' in: aScripter.
	self forms click: #imageValue in: aScripter.
	self forms pressKey: BlKeyboardKey end in: aScripter.
	aForm imageField imageText size
		timesRepeat: [ self forms pressKey: BlKeyboardKey backspace in: aScripter ].
	theShown := OrderedCollection new.
	theShown
		add: {aForm imageField releaseChoice.
				aForm imageField releaseCaptionText}.
	aScripter
		typeStep: [ :s | 
			s
				label: 'Type a tag';
				text: 'v1.1.750' ].
	aScripter pulseUntilReady.
	theShown
		add: {aForm imageField releaseChoice.
				aForm imageField releaseCaptionText}.
	self assert: aForm imageField imageText equals: 'v1.1.750'.
	self
		assert: theShown last
		equals: {#tag.
				'v1.1.750: a fixed tag, typed'}.
	self assert: theShown first first equals: #setting.
	self
		assert: (theShown first second
				beginsWith: 'v1.1.797: the latest release on GitHub, looked up ').
	self
		assert: (theShown first second endsWith: '(follows the workbench setting: latest)').
	self assert: aForm request spec imageSource origin equals: #typed.
	self
		assert: ((aScripter element query // #'profile-changes') all
				detect: [ :each | each visibility isGone not ]) text asString
		equals: 'Starting point · changed: GT release: v1.1.750 · choose it again to start from it'.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'fixtures' }
GtLNewSessionReleaseExamples >> workbenchWaitingFor: aTag [
	"A memory workbench on the release v1.1.796, whose next look-up finds aTag and ends only when endTheLookUpOf:in: says so."

	| aWorkbench |
	aWorkbench := self releases workbenchOnRelease: 'v1.1.796'.
	aWorkbench system scheduler: GtLDeferringScheduler new.
	self lookUps lead: aWorkbench system to: (self lookUps pageOf: aTag).
	^ aWorkbench
]
