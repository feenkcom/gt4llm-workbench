"
I test the rule of the GT release a new agent image downloads ({{gtClass:GtLReleaseChoice}}), without a network: the look-ups are played by fake processes ({{gtMethod:GtLReleaseChoiceExamples>>#publish:for:}}).

- The built-in profiles follow the workbench setting, by default the latest release; a new release changes no profile ({{gtMethod:GtLReleaseChoiceExamples>>#theBuiltInProfilesFollowTheSetting}}, {{gtMethod:GtLReleaseChoiceExamples>>#aRequestFollowsTheLatestReleaseByDefault}}).
- Offline, latest falls back to the workbench image's release with a note ({{gtMethod:GtLReleaseChoiceExamples>>#offlineLatestFallsBackWithANote}}); a development build says what it is; a GT that knows no release offers none ({{gtMethod:GtLReleaseChoiceExamples>>#anUnknownImageReleaseIsAProblemOnlyWhenNeeded}}).
- The setting and one request choose the latest, this workbench image's or a fixed tag; an old tag is refused ({{gtMethod:GtLReleaseChoiceExamples>>#theSettingRefusesV000AndOldTags}}, {{gtMethod:GtLReleaseChoiceExamples>>#aTagOlderThanTheOldestSupportedIsAProblem}}).
- The spec records the tag, the rule and where the tag came from ({{gtMethod:GtLReleaseChoiceExamples>>#theSpecRecordsTheRuleAndTheTag}}), where a tag is known from ({{gtMethod:GtLReleaseChoiceExamples>>#whereATagIsKnownFrom}}); a source that names no rule follows the setting ({{gtMethod:GtLReleaseChoiceExamples>>#aSourceThatNamesNoRuleFollowsTheSetting}}), and an empty setting is latest ({{gtMethod:GtLReleaseChoiceExamples>>#anEmptySettingIsTheDefaultLatest}}).
- launchWorkSession and listProfiles take and tell the release, and start a look-up without waiting ({{gtMethod:GtLReleaseChoiceExamples>>#launchWorkSessionStartsADueLookUpWithoutWaiting}}).
"
Class {
	#name : 'GtLReleaseChoiceExamples',
	#superclass : 'Object',
	#category : 'Gt4Llm-Workbench-Examples-Image',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Image'
}

{ #category : 'examples - choice' }
GtLReleaseChoiceExamples >> aChoiceIsReadFromText [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 one reading of a release choice for the form''s box, launchWorkSession and the setting: latest, workbenchImage (or workbench image), a tag, or empty for the workbench setting'>
	| theChoices |
	theChoices := #('latest' 'Latest' 'workbenchImage' 'workbench image' ' v1.1.800 ' '')
			collect: [ :each | GtLReleaseChoice fromText: each ].
	self
		assert: (theChoices collect: [ :each | each key ])
		equals: #(#latest #latest #workbenchImage #workbenchImage #tag #setting).
	self assert: (theChoices at: 5) tag equals: 'v1.1.800'.
	self
		assert: (theChoices collect: [ :each | each jsonValue ])
		equals: #('latest' 'latest' 'workbenchImage' 'workbenchImage' 'v1.1.800' nil).
	^ theChoices
]

{ #category : 'examples - image release' }
GtLReleaseChoiceExamples >> aDevelopmentBuildOffersTheReleaseItCameAfterAndSaysSo [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a workbench image that is a development build offers, as its own release, the release it was built after, and says so'>
	| aWorkbench aRequest |
	aWorkbench := self
			workbenchOn: (GtLWorkbenchImageGtBase
					developmentBuildAfter: 'v1.1.793'
					shipsTheWorkbench: false).
	aRequest := aWorkbench newRequest
			useWorkbenchImageRelease;
			yourself.
	self assert: aRequest spec imageSource tag equals: 'v1.1.793'.
	self
		assert: aWorkbench system workbenchImageGtBase releaseText
		equals: 'a development build after v1.1.793'.
	self
		assert: (aRequest draftSpec imageSource captionIn: aWorkbench)
		equals: 'v1.1.793: this workbench image''s release (this image is a development build after it)'.
	self
		assert: (aRequest notes
				anySatisfy: [ :each | each beginsWith: 'this workbench image is a development build after v1.1.793' ]).
	^ aRequest
]

{ #category : 'examples - mcp' }
GtLReleaseChoiceExamples >> aProfileSummaryNamesTheFallbackRelease [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/request-1.11 while the latest GT release is not known, listProfiles names the release a profile takes as this workbench image''s, not as the latest'>
	| aWorkbench aSummary |
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	aSummary := (GtLProfileSummaries of: aWorkbench) profiles
			detect: [ :each | each name = aWorkbench quickStartProfile name ].
	self
		assert: aSummary imageSource
		equals: 'GT release v1.1.796 (this workbench image''s: the latest is not known)'.
	self
		assert: (aSummary release beginsWith: 'v1.1.796: the latest GT release is not known (').
	^ aSummary
]

{ #category : 'examples - request' }
GtLReleaseChoiceExamples >> aRequestChoosesItsOwnRelease [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 one request takes the latest release, this workbench image''s or a fixed tag, whatever the setting says; an empty text follows the setting again'>
	| aWorkbench aRequest theTags |
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	self publish: 'v1.1.797' for: aWorkbench.
	aRequest := aWorkbench newRequest.
	theTags := OrderedCollection new.
	aRequest useWorkbenchImageRelease.
	theTags add: aRequest spec imageSource tag.
	aRequest useReleaseImage: 'v1.1.750'.
	theTags add: aRequest spec imageSource tag.
	aRequest useReleaseImage: 'latest'.
	theTags add: aRequest spec imageSource tag.
	aWorkbench settings
		at: #releaseOfNewImages
		put: GtLReleaseChoice workbenchImage.
	theTags add: aRequest spec imageSource tag.
	aRequest useReleaseImage: ''.
	theTags add: aRequest spec imageSource tag.
	self assert: aRequest draftSpec imageSource choice followsTheSetting.
	self
		assert: theTags asArray
		equals: #('v1.1.796' 'v1.1.750' 'v1.1.797' 'v1.1.797' 'v1.1.796').
	^ aRequest
]

{ #category : 'examples - request' }
GtLReleaseChoiceExamples >> aRequestFollowsTheLatestReleaseByDefault [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 by default a new agent image downloads the latest GT release; while it is not known (no look-up yet, offline) it gets the workbench image''s own release with a note, and Create works'>
	| aWorkbench aRequest |
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	self
		assert: aWorkbench settings releaseOfNewImages
		equals: GtLReleaseChoice latest.
	aRequest := aWorkbench newRequest.
	self assert: aRequest spec imageSource tag equals: 'v1.1.796'.
	self assert: aRequest spec imageSource origin equals: #workbenchImage.
	self assert: aRequest validate isEmpty.
	self
		assert: (aRequest notes
				anySatisfy: [ :each | each beginsWith: 'the latest GT release is not known (not looked up yet)' ]).
	self publish: 'v1.1.797' for: aWorkbench.
	self assert: aRequest spec imageSource tag equals: 'v1.1.797'.
	self assert: aRequest spec imageSource origin equals: #github.
	self assert: aRequest notes isEmpty.
	^ aRequest
]

{ #category : 'examples - request' }
GtLReleaseChoiceExamples >> aSourceThatNamesNoRuleFollowsTheSetting [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a release image source that names no rule follows the workbench setting GT release of new agent images'>
	| aWorkbench aRequest aSource |
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	self publish: 'v1.1.797' for: aWorkbench.
	aWorkbench settings
		at: #releaseOfNewImages
		put: GtLReleaseChoice workbenchImage.
	aSource := GtLReleaseImageSource new.
	self assert: aSource choice followsTheSetting.
	aRequest := aWorkbench newRequest.
	aRequest imageSource: aSource.
	self assert: aRequest spec imageSource tag equals: 'v1.1.796'.
	self assert: aRequest spec imageSource origin equals: #workbenchImage.
	^ aRequest
]

{ #category : 'examples - request' }
GtLReleaseChoiceExamples >> aTagOlderThanTheOldestSupportedIsAProblem [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a fixed tag older than the oldest GT release the workbench supports, or one that names no release, refuses Create with the reason'>
	| aWorkbench aRequest theProblems |
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	aRequest := aWorkbench newRequest.
	theProblems := #('v1.1.700' 'v1' 'v1.1.721' 'v1.2.0')
			collect: [ :aTag | 
				aRequest useReleaseImage: aTag.
				aRequest validate collect: [ :each | each text ] ].
	self
		assert: theProblems
		equals: {{'v1.1.700 is older than v1.1.721, the oldest GT release the workbench supports'}.
				{'v1 is not a release tag of the shape v1.2.3'}.
				#().
				#()}.
	self assert: GtLReleaseImageSource oldestSupportedTag equals: 'v1.1.721'.
	^ theProblems
]

{ #category : 'examples - setting' }
GtLReleaseChoiceExamples >> anEmptySettingIsTheDefaultLatest [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 an empty or blank GT release of new agent images in settings.json is the default, latest; the setting never follows itself'>
	| aWorkbench aType aFile aRequest |
	aType := (GtLWorkbenchSettings named: #releaseOfNewImages ifNone: [ nil ]) type.
	aFile := GtLWorkbenchSettingsFile new.
	self
		assert: (#('' '  ')
				collect: [ :aText | 
					(aFile settingsOfDictionary: {'releaseOfNewImages' -> aText} asDictionary)
						releaseOfNewImages ])
		equals: {GtLReleaseChoice latest.
				GtLReleaseChoice latest}.
	self assert: (aType valueOfJson: '  ') isNil.
	self assert: (aType problemOfJson: '') isNil.
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	self publish: 'v1.1.797' for: aWorkbench.
	aWorkbench settings
		at: #releaseOfNewImages
		put: GtLReleaseChoice workbenchSetting.
	self
		assert: aWorkbench settings releaseOfNewImages
		equals: GtLReleaseChoice latest.
	aRequest := aWorkbench newRequest.
	self assert: aRequest spec imageSource tag equals: 'v1.1.797'.
	self assert: aRequest spec imageSource origin equals: #github.
	self
		assert: ((aRequest draftSpec imageSource captionIn: aWorkbench)
				endsWith: '(follows the workbench setting: latest)').
	^ aRequest
]

{ #category : 'examples - request' }
GtLReleaseChoiceExamples >> anOldSpecReadsAsAFixedTag [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a spec that records no rule names a fixed tag, known from the spec'>
	| aSource |
	aSource := GtLReleaseImageSource new
			readSpecParameters: {'tag' -> 'v1.1.750'} asDictionary;
			yourself.
	self assert: aSource choice equals: (GtLReleaseChoice tag: 'v1.1.750').
	self assert: aSource origin equals: #spec.
	self assert: aSource tag equals: 'v1.1.750'.
	^ aSource
]

{ #category : 'examples - image release' }
GtLReleaseChoiceExamples >> anUnknownImageReleaseIsAProblemOnlyWhenNeeded [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a GT that knows no release of its own (no release tag, version 0.0.0) offers none, never v0.0.0: a request is refused until the latest release is known or a tag is named; no text tells an MCP client to type'>
	| aWorkbench aRequest theProblemCounts |
	self
		assert: (GtLWorkbenchImageGtBase
				tagOfVersion: (GtRlSemanticVersionNumber readFromString: 'v0.0.0'))
		equals: nil.
	self
		assert: (GtLWorkbenchImageGtBase
				tagOfVersion: (GtRlSemanticVersionNumber readFromString: 'v1.1.793'))
		equals: 'v1.1.793'.
	aWorkbench := self workbenchOnRelease: nil.
	aRequest := aWorkbench newRequest.
	theProblemCounts := OrderedCollection new.
	theProblemCounts add: aRequest validate size.
	self
		assert: (aRequest validate collect: [ :each | each text ]) asArray
		equals: {GtLReleaseChoice nothingKnownText}.
	self
		assert: (aRequest draftSpec imageSource captionIn: aWorkbench)
		equals: GtLReleaseChoice nothingKnownText , ' (follows the workbench setting: latest)'.
	self assert: (GtLReleaseChoice nothingKnownText includesSubstring: 'type') not.
	aRequest useReleaseImage: 'v1.1.796'.
	theProblemCounts add: aRequest validate size.
	aRequest useLatestRelease.
	self publish: 'v1.1.797' for: aWorkbench.
	theProblemCounts add: aRequest validate size.
	self assert: theProblemCounts asArray equals: #(1 0 0).
	^ aRequest
]

{ #category : 'examples - mcp' }
GtLReleaseChoiceExamples >> launchWorkSessionStartsADueLookUpWithoutWaiting [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/request-1.11 launchWorkSession and listProfiles start a due look-up of the latest GT release and do not wait for it: the launch takes the tag known now'>
	| aWorkbench aWorkSession theMcp |
	aWorkbench := GtLNewSessionReleaseExamples new workbenchWaitingFor: 'v1.1.797'.
	theMcp := GtLWorkbenchMcpToolsExamples new.
	theMcp
		call: (GtLLaunchWorkSessionTool new workbench: aWorkbench)
		with: {'prompt' -> 'Run the parser tests'.
				'noAgent' -> true} asDictionary.
	self assert: aWorkbench system latestGtRelease isRefreshing.
	aWorkSession := aWorkbench workSessions first.
	self assert: aWorkSession spec imageSource tag equals: 'v1.1.796'.
	aWorkbench system scheduler runPending.
	self assert: aWorkbench system latestGtRelease tag equals: 'v1.1.797'.
	aWorkbench system clock advance: GtLLatestGtRelease timeToKeepATag.
	theMcp
		call: (GtLListProfilesTool new workbench: aWorkbench)
		with: Dictionary new.
	self assert: aWorkbench system latestGtRelease isRefreshing.
	self assert: aWorkSession spec imageSource tag equals: 'v1.1.796'.
	^ aWorkSession
]

{ #category : 'examples - mcp' }
GtLReleaseChoiceExamples >> launchWorkSessionTakesLatestOrWorkbenchImage [
	<gtExample>
	<gtLRequirement: 'agent-workbench/client-13.1 agent-workbench/request-1.11 launchWorkSession''s releaseTag takes latest, workbenchImage or a tag, and listProfiles says which tag each release profile takes now and where it comes from'>
	| aWorkbench theTags anEdit aSummary |
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	self publish: 'v1.1.797' for: aWorkbench.
	anEdit := GtLLaunchWorkSessionTool new settingsEdits at: 'releaseTag'.
	theTags := #('latest' 'workbenchImage' 'v1.1.750')
			collect: [ :aText | 
				| aRequest |
				aRequest := aWorkbench newRequest.
				anEdit value: aRequest value: aText.
				aRequest spec imageSource tag ].
	self assert: theTags equals: #('v1.1.797' 'v1.1.796' 'v1.1.750').
	aSummary := (GtLProfileSummaries of: aWorkbench) profiles
			detect: [ :each | each name = aWorkbench quickStartProfile name ].
	self assert: aSummary imageSource equals: 'GT release v1.1.797 (latest)'.
	self
		assert: (aSummary release
				beginsWith: 'v1.1.797: the latest release on GitHub, looked up ').
	self
		assert: (aSummary release endsWith: '(follows the workbench setting: latest)').
	^ aSummary
]

{ #category : 'examples - request' }
GtLReleaseChoiceExamples >> offlineLatestFallsBackWithANote [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 a failed look-up of the latest GT release leaves Create working on the workbench image''s release; the note says why the latest is not taken'>
	| aWorkbench aRequest |
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	GtLLatestGtReleaseExamples new lead: aWorkbench system to: #neverEnds.
	aWorkbench system latestGtRelease refreshIfDue.
	self assert: aWorkbench system latestGtRelease failure notNil.
	aRequest := aWorkbench newRequest.
	self assert: aRequest validate isEmpty.
	self assert: aRequest spec imageSource tag equals: 'v1.1.796'.
	self
		assert: (aRequest notes
				anySatisfy: [ :each | 
					(each
						beginsWith: 'the latest GT release is not known (the look-up did not end within 10 seconds)')
						and: [ each includesSubstring: 'gets v1.1.796' ] ]).
	^ aRequest
]

{ #category : 'fixtures' }
GtLReleaseChoiceExamples >> publish: aTag for: aWorkbench [
	"GitHub has the release aTag, and aWorkbench looks it up."

	| theLookUps |
	theLookUps := GtLLatestGtReleaseExamples new.
	theLookUps lead: aWorkbench system to: (theLookUps pageOf: aTag).
	aWorkbench system clock advance: GtLLatestGtRelease timeToKeepATag.
	aWorkbench system latestGtRelease refreshIfDue.
	self assert: aWorkbench system latestGtRelease tag equals: aTag
]

{ #category : 'fixtures' }
GtLReleaseChoiceExamples >> specSourceOf: aRequest [
	^ (aRequest spec asDictionary at: 'image') at: 'source'
]

{ #category : 'examples - profiles' }
GtLReleaseChoiceExamples >> theBuiltInProfilesFollowTheSetting [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 the built-in release profiles name no tag: they follow the workbench setting GT release of new agent images, and a new release changes none of them'>
	| aWorkbench theProfiles theReleaseProfiles |
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	theProfiles := aWorkbench profiles.
	theReleaseProfiles := theProfiles
			select: [ :each | each template imageSource formChoice = #release ].
	self assert: theReleaseProfiles size >= 4.
	theReleaseProfiles
		do: [ :each | 
			self assert: each template imageSource choice followsTheSetting.
			self assert: each template imageSource tag isNil.
			self assert: (each template problemsFor: nil) isEmpty ].
	self publish: 'v1.1.797' for: aWorkbench.
	self assert: aWorkbench profiles asArray equals: theProfiles asArray.
	self
		assert: (aWorkbench profiles
				with: theProfiles
				collect: [ :aNow :anEarlier | aNow == anEarlier ]) asSet asArray
		equals: #(true).
	^ theReleaseProfiles
]

{ #category : 'examples - kinds' }
GtLReleaseChoiceExamples >> theKindsAreTheFormsChoices [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 each kind of release rule names its key, its label in the form and how a spec records it, and reads back from it'>
	| theKinds |
	theKinds := GtLReleaseChoice kinds.
	self
		assert: GtLReleaseChoice formChoices asArray
		equals: {#setting -> 'Workbench setting'.
				#latest -> 'Latest release'.
				#workbenchImage -> 'This workbench image''s'.
				#tag -> 'Fixed tag'}.
	self
		assert: (theKinds
				collect: [ :each | 
					| aChoice |
					aChoice := each withTag: 'v1.1.800'.
					GtLReleaseChoice fromSpecKind: aChoice specKind tag: aChoice tag ]) asArray
		equals: {GtLReleaseChoice workbenchSetting.
				GtLReleaseChoice latest.
				GtLReleaseChoice workbenchImage.
				GtLReleaseChoice tag: 'v1.1.800'}.
	self
		assert: (GtLReleaseChoice fromSpecKind: nil tag: 'v1.1.790')
		equals: (GtLReleaseChoice tag: 'v1.1.790').
	self assert: (GtLReleaseChoice tag: '  ') tag isNil.
	^ theKinds
]

{ #category : 'examples - request' }
GtLReleaseChoiceExamples >> theSettingChoosesTheWorkbenchImageRelease [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 with the setting GT release of new agent images on this workbench image''s, new agent images get the release the workbench image runs, also when a newer one is out'>
	| aWorkbench aRequest |
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	aWorkbench settings
		at: #releaseOfNewImages
		put: GtLReleaseChoice workbenchImage.
	aRequest := aWorkbench newRequest.
	self publish: 'v1.1.797' for: aWorkbench.
	self assert: aRequest spec imageSource tag equals: 'v1.1.796'.
	self assert: aRequest spec imageSource origin equals: #workbenchImage.
	self assert: aRequest notes isEmpty.
	aWorkbench settings at: #releaseOfNewImages put: GtLReleaseChoice latest.
	self assert: aRequest spec imageSource tag equals: 'v1.1.797'.
	^ aRequest
]

{ #category : 'examples - setting' }
GtLReleaseChoiceExamples >> theSettingRefusesV000AndOldTags [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 the setting GT release of new agent images takes latest, workbenchImage or a release tag not older than the oldest supported, as typed and in settings.json; empty is its default, latest'>
	| aType theRefusals |
	aType := (GtLWorkbenchSettings named: #releaseOfNewImages ifNone: [ nil ]) type.
	self assert: (aType valueFrom: 'latest') equals: GtLReleaseChoice latest.
	self
		assert: (aType valueFrom: ' workbench image ')
		equals: GtLReleaseChoice workbenchImage.
	self
		assert: (aType valueFrom: 'v1.2.0')
		equals: (GtLReleaseChoice tag: 'v1.2.0').
	self assert: (aType valueFrom: '') isNil.
	theRefusals := #('v0.0.0' 'v1.1.500' 'nightly')
			collect: [ :each | 
				[ aType valueFrom: each.
				nil ] on: Error do: [ :anError | anError messageText ] ].
	self
		assert: theRefusals
		equals: #('v0.0.0 is older than v1.1.721, the oldest GT release the workbench supports' 'v1.1.500 is older than v1.1.721, the oldest GT release the workbench supports' 'nightly is not a release tag of the shape v1.2.3').
	self assert: (aType problemOfJson: 'v0.0.0') notNil.
	self assert: (aType problemOfJson: 42) notNil.
	self assert: (aType problemOfJson: 'workbenchImage') isNil.
	self
		assert: (#('latest' 'workbenchImage' 'v1.2.0')
				collect: [ :each | aType jsonOf: (aType valueOfJson: each) ])
		equals: #('latest' 'workbenchImage' 'v1.2.0').
	self
		assert: GtLWorkbenchSettings new releaseOfNewImages
		equals: GtLReleaseChoice latest.
	^ aType
]

{ #category : 'examples - spec' }
GtLReleaseChoiceExamples >> theSpecRecordsTheRuleAndTheTag [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 the spec of a new work session records the GT release it downloads, the rule that gave it (latest, this workbench image''s or a fixed tag) and where the tag was known from'>
	| aWorkbench aRequest theSources |
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	self publish: 'v1.1.797' for: aWorkbench.
	aRequest := aWorkbench newRequest.
	theSources := OrderedCollection new.
	theSources add: (self specSourceOf: aRequest).
	aRequest useWorkbenchImageRelease.
	theSources add: (self specSourceOf: aRequest).
	aRequest useReleaseImage: 'v1.1.750'.
	theSources add: (self specSourceOf: aRequest).
	self
		assert: (theSources
				collect: [ :each | 
					{each at: 'tag'.
						each at: 'follows'.
						each at: 'knownFrom'} ]) asArray
		equals: #(#('v1.1.797' 'latest' 'github') #('v1.1.796' 'workbenchImage' 'workbenchImage') #('v1.1.750' 'tag' 'named')).
	self assert: ((self specSourceOf: aRequest) at: 'type') equals: 'release'.
	^ theSources
]

{ #category : 'examples - request' }
GtLReleaseChoiceExamples >> whereATagIsKnownFrom [
	<gtExample>
	<gtLRequirement: 'agent-workbench/request-1.11 the spec says where a fixed tag is known from: typed in the New session form, named by a script, a profile or launchWorkSession, or read from a spec that recorded none; a tag of the workbench setting says so'>
	| aWorkbench aRequest theOrigins |
	aWorkbench := self workbenchOnRelease: 'v1.1.796'.
	aRequest := aWorkbench newRequest.
	theOrigins := OrderedCollection new.
	aRequest useReleaseImage: 'v1.1.750'.
	theOrigins add: aRequest spec imageSource origin.
	aRequest useTypedRelease: 'v1.1.750'.
	theOrigins add: aRequest spec imageSource origin.
	aRequest imageSource: (GtLReleaseImageSource new tag: 'v1.1.750').
	theOrigins add: aRequest spec imageSource origin.
	aRequest useTheSettingsRelease.
	aWorkbench settings
		at: #releaseOfNewImages
		put: (GtLReleaseChoice tag: 'v1.1.760').
	theOrigins add: aRequest spec imageSource origin.
	self assert: theOrigins asArray equals: #(#named #typed #named #setting).
	self assert: aRequest spec imageSource tag equals: 'v1.1.760'.
	self
		assert: (aRequest draftSpec imageSource captionIn: aWorkbench)
		equals: 'v1.1.760: the tag of the workbench setting (follows the workbench setting: v1.1.760)'.
	^ theOrigins
]

{ #category : 'fixtures' }
GtLReleaseChoiceExamples >> workbenchOn: aWorkbenchImageGtBase [
	| aSystem |
	aSystem := GtLWorkbenchExamples new
			fakeEnvironmentWithHome: FileSystem memory / 'home'.
	aSystem
		managesSessions: true;
		workbenchImageGtBase: aWorkbenchImageGtBase;
		latestGtRelease: (GtLLatestGtRelease system: aSystem).
	^ GtLWorkbench root: FileSystem memory / 'workbench' system: aSystem
]

{ #category : 'fixtures' }
GtLReleaseChoiceExamples >> workbenchOnRelease: aTagOrNil [
	"A workbench in memory whose image runs the GT release aTagOrNil, may manage work sessions wherever the example runs, and has looked up no release; its look-ups are played by fake processes (GtLLatestGtReleaseExamples)."

	^ self
		workbenchOn: (GtLWorkbenchImageGtBase version: aTagOrNil shipsTheWorkbench: false)
]
