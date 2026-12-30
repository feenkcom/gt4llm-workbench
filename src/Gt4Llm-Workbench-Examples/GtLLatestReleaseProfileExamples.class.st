"
I test the profiles that follow the latest GT release ({{gtClass:GtLLatestReleaseProfile}}), without a network.

- The built-in release profiles of a workbench name the release its image runs, then the one it looked up; they are made again only for a new release, and two workbenches keep their own.
- A client profile keeps the tag it names, or follows the latest release.
- The New session form, launchWorkSession and a request from an earlier profile take the release known now.
- With no release known the quick start stays a release profile, and its request says that the tag is not resolved.

The fixtures give a memory workbench the release of its image ({{gtMethod:GtLLatestReleaseProfileExamples>>#workbenchOnRelease:}}) and let it look up a newer one ({{gtMethod:GtLLatestReleaseProfileExamples>>#publish:for:}}).
"
Class {
	#name : 'GtLLatestReleaseProfileExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Model',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Model'
}

{ #category : 'examples' }
GtLLatestReleaseProfileExamples >> aClientProfileKeepsItsTagOrFollowsTheLatest [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-2.1 agent-workbench/request-1.11 a client profile that names a GT release itself keeps it when the workbench looks up a newer one; one that answers a latest release profile follows it'>
	| aWorkbench theTags theSelectors |
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	theSelectors := #(#exampleClientPinnedRelease #exampleClientLatestRelease).
	[ GtLWorkbenchProfile class
		compileSilently: 'exampleClientPinnedRelease
	<gtLWorkbenchProfile: 71>
	^ self
		name: ''Client: pinned''
		description: ''For examples''
		template: (self imageTemplateFrom: (GtLReleaseImageSource tag: ''v1.1.700''))'
			classified: 'examples - client profile';
		compileSilently: 'exampleClientLatestRelease
	<gtLWorkbenchProfile: 72>
	^ GtLLatestReleaseProfile
		name: ''Client: latest''
		description: ''For examples''
		template: (self imageTemplateFrom: (GtLReleaseImageSource tag: self defaultReleaseTag))'
			classified: 'examples - client profile'.
	theTags := #('v1.1.797' 'v1.1.798')
			collect: [ :aTag | 
				self publish: aTag for: aWorkbench.
				#('Client: pinned' 'Client: latest')
					collect: [ :aName | (aWorkbench profileNamed: aName) template imageSource tag ] ] ]
		ensure: [ theSelectors
				do: [ :each | GtLWorkbenchProfile class removeSelectorSilently: each ] ].
	self
		assert: theTags
		equals: #(#('v1.1.700' 'v1.1.797') #('v1.1.700' 'v1.1.798')).
	^ theTags
]

{ #category : 'examples' }
GtLLatestReleaseProfileExamples >> aLaunchWithoutAProfileNameTakesTheLatestRelease [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/request-1.11 launchWorkSession without a profileName starts from the quick-start profile, on the latest GT release its workbench knows'>
	| aWorkbench aSpec |
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	self publish: 'v1.1.797' for: aWorkbench.
	GtLWorkbenchMcpToolsExamples new
		call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
		with: {'prompt' -> 'Run the parser tests'} asDictionary.
	aSpec := aWorkbench workSessions first spec.
	self assert: aSpec profileName equals: 'GT release + Claude in Terminal'.
	self assert: aSpec imageSource tag equals: 'v1.1.797'.
	^ aSpec
]

{ #category : 'examples' }
GtLLatestReleaseProfileExamples >> aProfileOfAnotherImageSourceIsOfferedAsItIs [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-2.1 agent-workbench/request-1.11 a client profile that would follow the latest release but whose template has another image source is offered as it is, and breaks neither the other profiles nor a request made from it'>
	| aWorkbench aTemplate anAdded aRequest |
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	aTemplate := GtLWorkbenchProfile releaseWithClaudeInTerminal template snapshot.
	aTemplate image source: GtLLocalBuildImageSource new.
	anAdded := aWorkbench
			addProfile: (GtLLatestReleaseProfile
					name: 'Not a release'
					description: 'For examples'
					template: aTemplate).
	self publish: 'v1.1.797' for: aWorkbench.
	self assert: aWorkbench profiles first == anAdded.
	aRequest := GtLWorkSessionRequest workbench: aWorkbench profile: anAdded.
	self assert: aRequest draftSpec imageSource formChoice equals: #localBuild.
	self assert: aRequest bringUpToDate not.
	self assert: aWorkbench newRequest spec imageSource tag equals: 'v1.1.797'.
	^ aWorkbench
]

{ #category : 'examples' }
GtLLatestReleaseProfileExamples >> aRequestFromAnEarlierProfileTakesTheReleaseKnownNow [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a request made from a release profile that was offered before a newer release was looked up names the newer one'>
	| aWorkbench aProfile aRequest |
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	aProfile := aWorkbench quickStartProfile.
	self publish: 'v1.1.797' for: aWorkbench.
	aRequest := GtLWorkSessionRequest workbench: aWorkbench profile: aProfile.
	self assert: aRequest spec imageSource tag equals: 'v1.1.797'.
	aRequest useReleaseImage: 'v1.1.700'.
	self assert: aRequest spec imageSource tag equals: 'v1.1.700'.
	aRequest useProfileImageSource.
	self assert: aRequest spec imageSource tag equals: 'v1.1.797'.
	^ aRequest
]

{ #category : 'examples' }
GtLLatestReleaseProfileExamples >> beforeAnyLookUpTheProfilesNameTheWorkbenchImagesRelease [
	"A release no image that runs me has, so that the running image's own is not taken for it."

	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 until the latest GT release was looked up, the release profiles and their requests name the release of the workbench image'>
	| aWorkbench |
	aWorkbench := self workbenchOnRelease: 'v0.0.1'.
	self assert: aWorkbench system latestGtRelease fetchedTag isNil.
	self assert: (self releaseTagsOf: aWorkbench profiles) equals: #('v0.0.1').
	self assert: aWorkbench newRequest spec imageSource tag equals: 'v0.0.1'.
	^ aWorkbench
]

{ #category : 'fixtures' }
GtLLatestReleaseProfileExamples >> publish: aTag for: aWorkbench [
	"GitHub has the release aTag, and aWorkbench looks it up."

	| theLookUps |
	theLookUps := GtLLatestGtReleaseExamples new.
	theLookUps lead: aWorkbench system to: (theLookUps pageOf: aTag).
	aWorkbench system clock advance: GtLLatestGtRelease timeToKeepATag.
	aWorkbench system latestGtRelease refreshIfDue.
	self assert: aWorkbench system latestGtRelease tag equals: aTag
]

{ #category : 'fixtures' }
GtLLatestReleaseProfileExamples >> releaseTagsOf: theProfiles [
	"The tags the release profiles name, each once."

	^ ((theProfiles collect: [ :each | each template imageSource ])
		select: [ :each | each formChoice = #release ]
		thenCollect: [ :each | each tag ]) asSet asArray
]

{ #category : 'examples' }
GtLLatestReleaseProfileExamples >> theFormOffersTheLatestRelease [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 agent-workbench/request-12.4 choosing GT release in the New session form fills in the latest release the request''s workbench knows at that time'>
	| aWorkbench aRequest aForms aScripter aForm |
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	aRequest := aWorkbench newRequest.
	aForms := GtLWorkbenchRequestFormExamples new.
	aScripter := aForms scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self assert: aForm imageField imageText equals: 'v1.1.796'.
	self publish: 'v1.1.797' for: aWorkbench.
	aForms click: #localBuild in: aScripter.
	self assert: aRequest draftSpec imageSource formChoice equals: #localBuild.
	aForms click: #release in: aScripter.
	self assert: aForm imageField imageText equals: 'v1.1.797'.
	self assert: aRequest spec imageSource tag equals: 'v1.1.797'.
	GtLWorkbenchScripterExamples new assertNoRenderingErrorsIn: aScripter.
	^ aScripter
]

{ #category : 'examples' }
GtLLatestReleaseProfileExamples >> theProfilesFollowANewRelease [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 every built-in release profile names the latest GT release its workbench knows, and a newer one once that is looked up'>
	| aWorkbench theNames |
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	theNames := aWorkbench profiles collect: [ :each | each name ].
	self publish: 'v1.1.797' for: aWorkbench.
	self assert: (self releaseTagsOf: aWorkbench profiles) equals: #('v1.1.797').
	self publish: 'v1.1.798' for: aWorkbench.
	self assert: (self releaseTagsOf: aWorkbench profiles) equals: #('v1.1.798').
	self
		assert: (aWorkbench profiles collect: [ :each | each name ])
		equals: theNames.
	^ aWorkbench
]

{ #category : 'examples' }
GtLLatestReleaseProfileExamples >> theProfilesStayTheSameObjectsWhileTheReleaseDoes [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a profile stays the same object while the latest GT release stays the same, also after a look-up that found no other; a new release makes the profiles again'>
	| aWorkbench theProfiles |
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	theProfiles := aWorkbench profiles.
	self publish: 'v1.1.796' for: aWorkbench.
	theProfiles
		with: aWorkbench profiles
		do: [ :aProfile :aLaterOne | self assert: aProfile == aLaterOne ].
	self publish: 'v1.1.797' for: aWorkbench.
	self
		assert: aWorkbench quickStartProfile name
		equals: 'GT release + Claude in Terminal'.
	self assert: (theProfiles includes: aWorkbench quickStartProfile) not.
	^ aWorkbench
]

{ #category : 'examples' }
GtLLatestReleaseProfileExamples >> twoWorkbenchesKeepTheirOwnRelease [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a release one workbench looked up changes no profile and no request of another workbench, also when both start from the same profile object'>
	| aWorkbench anOther aProfile |
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	anOther := self workbenchOnRelease: 'v1.1.750'.
	aProfile := GtLWorkbenchProfile releaseWithClaudeInTerminal.
	self publish: 'v1.1.797' for: aWorkbench.
	self assert: (self releaseTagsOf: aWorkbench profiles) equals: #('v1.1.797').
	self assert: (self releaseTagsOf: anOther profiles) equals: #('v1.1.750').
	self
		assert: ({aWorkbench.
				anOther}
				collect: [ :each | (aProfile forWorkbench: each) template imageSource tag ])
		equals: #('v1.1.797' 'v1.1.750').
	self
		assert: ({aWorkbench.
				anOther}
				collect: [ :each | (GtLWorkSessionRequest workbench: each profile: aProfile) spec imageSource tag ])
		equals: #('v1.1.797' 'v1.1.750').
	self
		assert: aProfile template imageSource tag
		equals: GtLWorkbenchProfile defaultReleaseTag.
	^ {aWorkbench.
		anOther}
]

{ #category : 'examples' }
GtLLatestReleaseProfileExamples >> withNoReleaseKnownTheQuickStartStaysAReleaseAndSaysSo [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 while no GT release is known the quick-start profile stays the release profile, never a local build, and its request says that the release tag is not resolved; a look-up resolves it'>
	| aWorkbench aRequest aForms aScripter aForm theProblem |
	theProblem := 'the release tag is not resolved'.
	aWorkbench := self workbenchOnRelease: nil.
	self
		assert: aWorkbench quickStartProfile name
		equals: 'GT release + Claude in Terminal'.
	aRequest := aWorkbench newRequest.
	aForms := GtLWorkbenchRequestFormExamples new.
	aScripter := aForms scripterOnFormOf: aRequest.
	aForm := (aScripter element query // GtLWorkSessionRequestElement) anyOne.
	self assert: aForm imageField imageText equals: ''.
	self
		assert: (aForm problemTexts anySatisfy: [ :each | each includesSubstring: theProblem ]).
	self assert: aForm isCreateEnabled not.
	aForms click: #release in: aScripter.
	self
		assert: (aForm problemTexts anySatisfy: [ :each | each includesSubstring: theProblem ]).
	self publish: 'v1.1.797' for: aWorkbench.
	self assert: aWorkbench newRequest validate isEmpty.
	self
		assert: aWorkbench quickStartProfile name
		equals: 'GT release + Claude in Terminal'.
	^ aScripter
]

{ #category : 'fixtures' }
GtLLatestReleaseProfileExamples >> workbenchOnRelease: aTagOrNil [
	"A workbench in memory whose image runs the GT release aTagOrNil, may manage work sessions wherever the example runs, and has looked up no release; its only profiles are the built-in ones."

	| aSystem |
	aSystem := GtLWorkbenchExamples new
			fakeEnvironmentWithHome: FileSystem memory / 'home'.
	aSystem
		managesSessions: true;
		workbenchImageGtBase: (GtLWorkbenchImageGtBase version: aTagOrNil shipsTheWorkbench: false);
		latestGtRelease: (GtLLatestGtRelease system: aSystem).
	^ GtLWorkbench root: FileSystem memory / 'workbench' system: aSystem
]
