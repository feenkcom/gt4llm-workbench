"
I test how the New session form ({{gtClass:GtLWorkSessionRequestElement}}) and its request follow the latest GT release, without a network.

- The form starts the look-up and never waits for it; a release that arrives while it is open shows at once, and disturbs no text being typed ({{gtMethod:GtLNewSessionReleaseExamples>>#aNewReleaseArrivesInTheOpenForm}}, {{gtMethod:GtLNewSessionReleaseExamples>>#textBeingTypedIsNotDisturbed}}).
- What the user chose stays: a typed tag, also the very one offered, another image source and every other edit ({{gtMethod:GtLNewSessionReleaseExamples>>#aTypedTagStays}}, {{gtMethod:GtLNewSessionReleaseExamples>>#anImageTheUserChoseStaysUntilAProfileIsChosen}}).
- A kept draft is shown up to date; a request handed to Create, a closed form and a failed look-up change nothing.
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
GtLNewSessionReleaseExamples >> aClosedFormIsNotUpdated [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a New session form that was closed is not updated when the look-up it started ends, nor is its draft; the next form shows the release found'>
	| aWorkbench aDraft aScripter aForm theProfiles |
	aWorkbench := self workbenchWaitingFor: 'v1.1.797'.
	aDraft := aWorkbench newSessionDraft.
	aScripter := self forms scripterOnFormOf: aDraft.
	aForm := self formIn: aScripter.
	theProfiles := aForm shownProfiles.
	aForm removeFromParent.
	aScripter pulseUntilReady.
	self endTheLookUpOf: aWorkbench in: aScripter.
	self assert: aForm shownProfiles equals: theProfiles.
	self assert: aForm imageField imageText equals: 'v1.1.796'.
	self assert: aDraft spec imageSource tag equals: 'v1.1.796'.
	aScripter := self forms scripterOnFormOf: aWorkbench newSessionDraft.
	self assert: (self formIn: aScripter) imageField imageText equals: 'v1.1.797'.
	^ aScripter
]

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> aCreatedRequestStaysAsItIs [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a release found after Create changes neither the request that was handed to Create, nor the form that still shows it, nor the work session'>
	| aWorkbench aRequest aScripter aForm aProfile aWorkSession |
	aWorkbench := self workbenchWaitingFor: 'v1.1.797'.
	aRequest := aWorkbench newRequest.
	aRequest prompt: 'Run the parser tests'.
	aProfile := aRequest profile.
	aScripter := self forms scripterOnFormOf: aRequest.
	aForm := self formIn: aScripter.
	self assert: aRequest isHandedToCreate not.
	self forms click: #create in: aScripter.
	self assert: aRequest isHandedToCreate.
	aWorkSession := aWorkbench workSessions anyOne.
	aWorkbench system scheduler runPending.
	aScripter pulseUntilReady.
	self assert: aWorkbench system latestGtRelease tag equals: 'v1.1.797'.
	self assert: aRequest bringUpToDate not.
	self assert: aRequest profile == aProfile.
	self assert: aRequest spec imageSource tag equals: 'v1.1.796'.
	self assert: aForm imageField imageText equals: 'v1.1.796'.
	self assert: aWorkSession spec imageSource tag equals: 'v1.1.796'.
	self assert: aWorkbench newRequest spec imageSource tag equals: 'v1.1.797'.
	^ aWorkSession
]

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> aFailedLookUpChangesNothing [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a look-up that fails, or finds the release already offered, leaves the open New session form as it is, down to the plan it shows'>
	^ {''.
		self lookUps pageOf: 'v1.1.796'}
		collect: [ :aUrl | 
			| aWorkbench aScripter aForm theProfiles aPlan |
			aWorkbench := self workbenchWaitingFor: 'v1.1.797'.
			self lookUps lead: aWorkbench system to: aUrl.
			aScripter := self forms scripterOnFormOf: aWorkbench newRequest.
			aForm := self formIn: aScripter.
			theProfiles := aForm shownProfiles.
			aPlan := aForm previewed.
			self endTheLookUpOf: aWorkbench in: aScripter.
			self
				assert: aWorkbench system latestGtRelease failure isNil
				equals: aUrl notEmpty.
			self assert: aForm shownProfiles equals: theProfiles.
			self assert: aForm previewed == aPlan.
			self assert: aForm imageField imageText equals: 'v1.1.796'.
			aScripter ]
]

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> aKeptDraftIsShownUpToDate [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 agent-workbench/request-4.14 a New session draft kept while its form was closed is shown again on the release found meanwhile, with its profile highlighted and its edits kept'>
	| aWorkbench aDraft aScripter aForm |
	aWorkbench := self profiles workbenchOnRelease: 'v1.1.796'.
	aDraft := aWorkbench newSessionDraft.
	aDraft useWindowChoice: #headless.
	self profiles publish: 'v1.1.797' for: aWorkbench.
	self assert: (aWorkbench profiles identityIncludes: aDraft profile) not.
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

{ #category : 'examples - request' }
GtLNewSessionReleaseExamples >> aRequestAndItsProfileNameOneRelease [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a request, its profile and the profile digest its spec records name the same GT release, also when it was made from an earlier profile object or brought up to date'>
	| aWorkbench anEarlierProfile aDraft theRequests |
	aWorkbench := self profiles workbenchOnRelease: 'v1.1.796'.
	anEarlierProfile := aWorkbench quickStartProfile.
	aDraft := aWorkbench newRequest.
	self profiles publish: 'v1.1.797' for: aWorkbench.
	aDraft bringUpToDate.
	theRequests := {aDraft.
			GtLWorkSessionRequest workbench: aWorkbench profile: anEarlierProfile}.
	theRequests
		do: [ :each | 
			self assert: each spec imageSource tag equals: 'v1.1.797'.
			self assert: each profile template imageSource tag equals: 'v1.1.797'.
			self
				assert: ((each spec asDictionary at: 'profile') at: 'digest')
				equals: aWorkbench quickStartProfile digest ].
	self assert: anEarlierProfile template imageSource tag equals: 'v1.1.796'.
	^ theRequests
]

{ #category : 'examples - request' }
GtLNewSessionReleaseExamples >> aRequestOfEarlierCodeKeepsItsTag [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a request made by code that did not record who chose its image source, such as a draft in an image that loads this version, keeps its release tag when brought up to date, and takes the profile offered now'>
	| aWorkbench aRequest |
	aWorkbench := self profiles workbenchOnRelease: 'v1.1.796'.
	aRequest := aWorkbench newRequest.
	aRequest instVarNamed: #usesProfileImage put: nil.
	aRequest instVarNamed: #isHandedToCreate put: nil.
	self profiles publish: 'v1.1.797' for: aWorkbench.
	self assert: aRequest bringUpToDate.
	self assert: aRequest profile == aWorkbench quickStartProfile.
	self assert: aRequest spec imageSource tag equals: 'v1.1.796'.
	aRequest useProfileImageSource.
	self assert: aRequest spec imageSource tag equals: 'v1.1.797'.
	^ aRequest
]

{ #category : 'examples - request' }
GtLNewSessionReleaseExamples >> aRequestWhoseProfileIsGoneStaysAsItIs [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a request whose profile the workbench no longer offers by its name stays as it is when brought up to date'>
	| aWorkbench aProfile aRequest |
	aWorkbench := self profiles workbenchOnRelease: 'v1.1.796'.
	aProfile := GtLLatestReleaseProfile
			name: 'No longer offered'
			description: 'For examples'
			template: aWorkbench quickStartProfile template snapshot.
	aRequest := GtLWorkSessionRequest workbench: aWorkbench profile: aProfile.
	self profiles publish: 'v1.1.797' for: aWorkbench.
	self assert: aRequest bringUpToDate not.
	self assert: aRequest profile == aProfile.
	self assert: aRequest spec imageSource tag equals: 'v1.1.796'.
	^ aRequest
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

{ #category : 'examples - request' }
GtLNewSessionReleaseExamples >> anAddedProfileFollowsTheLatestRelease [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-2.1 agent-workbench/request-1.11 a profile added to a workbench is offered at its place on the latest GT release if it follows it, as the same object while the release stays; every other added profile stays the very object that was added'>
	| aWorkbench aFollowing aPlain |
	aWorkbench := self profiles workbenchOnRelease: 'v1.1.796'.
	aPlain := aWorkbench addProfile: GtLWorkbenchExamples new fakeProfile.
	aFollowing := aWorkbench
			addProfile: (GtLLatestReleaseProfile
					name: 'Added'
					description: 'For examples'
					template: GtLWorkbenchProfile releaseWithClaudeInTerminal template).
	#('v1.1.797' 'v1.1.798')
		do: [ :aTag | 
			| anOffered |
			self profiles publish: aTag for: aWorkbench.
			anOffered := aWorkbench profiles first.
			self assert: anOffered name equals: 'Added'.
			self assert: anOffered template imageSource tag equals: aTag.
			self assert: aWorkbench profiles first == anOffered.
			self assert: aWorkbench profiles second == aPlain.
			self assert: aWorkbench newRequest profile == aWorkbench quickStartProfile ].
	self
		assert: (aWorkbench profiles count: [ :each | each name = 'Added' ])
		equals: 1.
	self
		assert: (aWorkbench currentProfileFor: aFollowing) == aWorkbench profiles first.
	^ aWorkbench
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

{ #category : 'examples - request' }
GtLNewSessionReleaseExamples >> anImageTheUserChoseStaysUntilAProfileIsChosen [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 an image source the user or a script chose stays when a request is brought up to date, also the release already offered; its profile is the one offered now, and choosing a profile afresh follows the latest release again'>
	| aWorkbench theEdits |
	theEdits := {[ :aRequest | aRequest useReleaseImage: 'v1.1.796' ].
			[ :aRequest | aRequest useImageChoice: #release text: 'v1.1.796' ].
			[ :aRequest | aRequest useReleaseImage: 'v1.1.700' ].
			[ :aRequest | aRequest useLocalBuild: 'v1.1.796' ]}.
	theEdits
		do: [ :anEdit | 
			| aRequest aSource |
			aWorkbench := self profiles workbenchOnRelease: 'v1.1.796'.
			aRequest := aWorkbench newRequest.
			self assert: aRequest usesProfileImage.
			anEdit value: aRequest.
			self assert: aRequest usesProfileImage not.
			aSource := aRequest spec imageSource asSpecDictionary.
			self profiles publish: 'v1.1.797' for: aWorkbench.
			self assert: aRequest bringUpToDate.
			self assert: aRequest spec imageSource asSpecDictionary equals: aSource.
			self assert: aRequest profile == aWorkbench quickStartProfile.
			aRequest profile: aWorkbench quickStartProfile.
			self profiles publish: 'v1.1.798' for: aWorkbench.
			aRequest bringUpToDate.
			self assert: aRequest spec imageSource tag equals: 'v1.1.798' ].
	^ aWorkbench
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
GtLNewSessionReleaseExamples >> profiles [
	^ GtLLatestReleaseProfileExamples new
]

{ #category : 'examples - request' }
GtLNewSessionReleaseExamples >> profilesOfOneNameAreNotMixedUp [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 agent-workbench/client-2.1 a request keeps following its own profile when an added profile has the same name, and stays as it is when no single profile of its kind has that name'>
	| aWorkbench aBuiltIn aRequest aPlain aPlainRequest anUnclearRequest |
	aWorkbench := self profiles workbenchOnRelease: 'v1.1.796'.
	aRequest := aWorkbench newRequest.
	aBuiltIn := aRequest profile.
	aPlain := GtLWorkbenchProfile
			name: aBuiltIn name
			description: 'For examples'
			template: aBuiltIn template snapshot.
	aWorkbench addProfile: aPlain.
	self assert: aRequest bringUpToDate not.
	self assert: aRequest profile == aBuiltIn.
	aPlainRequest := GtLWorkSessionRequest workbench: aWorkbench profile: aPlain.
	self profiles publish: 'v1.1.797' for: aWorkbench.
	self assert: aRequest bringUpToDate.
	self assert: aRequest profile class equals: GtLLatestReleaseProfile.
	self assert: aRequest spec imageSource tag equals: 'v1.1.797'.
	self assert: aPlainRequest bringUpToDate not.
	self assert: aPlainRequest spec imageSource tag equals: 'v1.1.796'.
	anUnclearRequest := GtLWorkSessionRequest
			workbench: aWorkbench
			profile: aRequest profile.
	aWorkbench
		addProfile: (GtLLatestReleaseProfile
				name: aBuiltIn name
				description: 'For examples'
				template: aBuiltIn template snapshot).
	self profiles publish: 'v1.1.798' for: aWorkbench.
	self assert: anUnclearRequest bringUpToDate not.
	self assert: anUnclearRequest spec imageSource tag equals: 'v1.1.797'.
	^ aWorkbench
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
GtLNewSessionReleaseExamples >> theHighlightedProfileGivesItsImageCodeBack [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-9.17 agent-workbench/request-3.8 the agent image code that is active in the New session form is the request''s, also when a click on the profile already chosen takes back a copy of this workbench image, whose default is another one'>
	| aWorkbench aRequest aScripter |
	aWorkbench := self profiles workbenchOnRelease: 'v1.1.796'.
	aRequest := aWorkbench newRequest.
	aRequest useCopyOfInstallation: FileLocator imageDirectory fullName.
	self assert: aRequest codePolicy formChoice equals: #workbenchImage.
	aScripter := self forms scripterOnFormOf: aRequest.
	self
		assert: (aScripter element query // #'code-policy-workbenchImage') anyOne isActivated.
	self forms
		click: ('profile-'
				, (aWorkbench profiles identityIndexOf: aRequest profile) printString)
				asSymbol
		in: aScripter.
	self assert: aRequest codePolicy formChoice equals: #newer.
	self
		assert: ((aScripter element query // #'code-policy' // BrToggle) all
				select: [ :each | each isActivated ]
				thenCollect: [ :each | each id asSymbol ]) asArray
		equals: #(#'code-policy-newer').
	self assert: aRequest spec imageSource tag equals: 'v1.1.796'.
	^ aScripter
]

{ #category : 'examples - form' }
GtLNewSessionReleaseExamples >> theHighlightedProfileGivesItsReleaseBack [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 agent-workbench/request-3.8 a click on the profile already chosen gives back its image source and the latest release after the user typed a tag, or in a draft made by earlier code; every other edit stays, also a half typed one'>
	^ {[ :aRequest | aRequest useReleaseImage: 'v1.1.700' ].
		[ :aRequest | 
		aRequest
			instVarNamed: #usesProfileImage put: nil;
			instVarNamed: #isHandedToCreate put: nil ]}
		collect: [ :aPreparation | 
			| aWorkbench aRequest aScripter aForm |
			aWorkbench := self profiles workbenchOnRelease: 'v1.1.796'.
			aRequest := aWorkbench newRequest.
			aRequest useWindowChoice: #headless.
			aPreparation value: aRequest.
			self profiles publish: 'v1.1.797' for: aWorkbench.
			aScripter := self forms scripterOnFormOf: aRequest.
			aForm := self formIn: aScripter.
			self forms
				type: 'Fix parser'
				into: #title
				in: aScripter.
			self forms
				type: 'half'
				into: #controlPort
				in: aScripter.
			self assert: aForm imageField imageText ~= 'v1.1.797'.
			self forms
				click: ('profile-'
						, (aForm shownProfiles identityIndexOf: aRequest profile) printString)
						asSymbol
				in: aScripter.
			self assert: aRequest usesProfileImage.
			self assert: aForm imageField imageText equals: 'v1.1.797'.
			self assert: aRequest spec imageSource tag equals: 'v1.1.797'.
			self assertForm: aForm offersTheProfilesOf: aWorkbench.
			self assert: aForm imageField windowChoice equals: #headless.
			self assert: aRequest spec vmMode equals: #headless.
			self assert: aRequest title equals: 'Fix parser'.
			self
				assert: (aForm query // #controlPort) anyOne text asString
				equals: 'half'.
			aScripter ]
]

{ #category : 'examples - request' }
GtLNewSessionReleaseExamples >> theOtherEditsStayAndTheReleaseFollows [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a request brought up to date takes the new release and keeps every other edit; a window, a port or an agent image code the user chose does not hold the release back'>
	| aWorkbench aRequest |
	aWorkbench := self profiles workbenchOnRelease: 'v1.1.796'.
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
	self assert: aRequest bringUpToDate not.
	self profiles publish: 'v1.1.797' for: aWorkbench.
	self assert: aRequest bringUpToDate.
	self assert: aRequest bringUpToDate not.
	self assert: aRequest spec imageSource tag equals: 'v1.1.797'.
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

{ #category : 'fixtures' }
GtLNewSessionReleaseExamples >> workbenchWaitingFor: aTag [
	"A memory workbench on the release v1.1.796, whose next look-up finds aTag and ends only when endTheLookUpOf:in: says so."

	| aWorkbench |
	aWorkbench := self profiles workbenchOnRelease: 'v1.1.796'.
	aWorkbench system scheduler: GtLDeferringScheduler new.
	self lookUps lead: aWorkbench system to: (self lookUps pageOf: aTag).
	^ aWorkbench
]
