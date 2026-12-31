"
I am an image source that installs a GT release of feenkcom/gtoolkit from GitHub. Which release is a rule I hold ({{gtClass:GtLReleaseChoice}}): the spec of Create resolves it to a tag ({{gtMethod:GtLReleaseImageSource>>#resolveIn:}}) and records the tag, the rule (follows) and where the tag was known from (knownFrom); a spec without follows names a fixed tag, known from the spec. Where a tag is known from has one vocabulary ({{gtMethod:GtLReleaseImageSource>>#origin}}). A source that names no rule follows the workbench setting ({{gtMethod:GtLReleaseImageSource>>#choice}}); {{gtMethod:GtLReleaseImageSource>>#tag:}} is the one way to name a fixed tag.

My plan fragment has two steps ({{gtMethod:GtLReleaseImageSource>>#addProvisioningActionsTo:from:planner:}}): the download of the release's zip into the release cache `downloads/` of the root, which all work sessions share ({{gtClass:GtLDownloadAction}}: one download at a time, checked against the sha256 published beside the asset, reused when it is there), then its unpack into the installation folder ({{gtClass:GtLUnpackReleaseAction}}). My tag is the installation's version, so I need no step that records it.

Whether the release carries the workbench code is judged from its tag against the setting First GT release with the workbench ({{gtMethod:GtLReleaseImageSource>>#agentImageCodeIn:}}). My persisted type is release. A tag that is not resolved, not of the shape v1.2.3, or older than the oldest supported release ({{gtMethod:GtLReleaseImageSource class>>#oldestSupportedTag}}) is a problem of the request ({{gtMethod:GtLReleaseImageSource class>>#problemsOfTag:}}).
"
Class {
	#name : 'GtLReleaseImageSource',
	#superclass : 'GtLImageSource',
	#instVars : [
		'choice',
		'tag',
		'origin',
		'releasePlatform'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'instance creation' }
GtLReleaseImageSource class >> choice: aReleaseChoice [
	^ self new setChoice: aReleaseChoice
]

{ #category : 'instance creation' }
GtLReleaseImageSource class >> choice: aReleaseChoice knownFrom: anOrigin [
	"anOrigin says where a fixed tag is known from (origin); #typed for the form's box."

	^ (self choice: aReleaseChoice) setOrigin: anOrigin
]

{ #category : 'instance creation' }
GtLReleaseImageSource class >> followingTheSetting [
	"What the built-in profiles name: the release of the workbench setting GT release of new agent images."

	^ self choice: GtLReleaseChoice workbenchSetting
]

{ #category : 'form' }
GtLReleaseImageSource class >> formLabel [
	<gtLWorkbenchFormChoice: 2>
	^ 'GT release'
]

{ #category : 'persistence' }
GtLReleaseImageSource class >> jsonType [
	^ 'release'
]

{ #category : 'constants' }
GtLReleaseImageSource class >> oldestSupportedTag [
	"The oldest GT release a new agent image may run: the workbench refuses an older tag. Agent-image code uses only the APIs this release has."

	^ 'v1.1.721'
]

{ #category : 'validating' }
GtLReleaseImageSource class >> problemsOfTag: aStringOrNil [
	"Why a new agent image cannot download the release of tag aStringOrNil: none is named yet, a tag not of the shape v1.2.3 names no release, and one older than the oldest supported release is refused."

	(aStringOrNil isNil or: [ aStringOrNil trimBoth isEmpty ])
		ifTrue: [ ^ {'no tag yet: name a release tag of the shape v1.2.3'} ].
	(aStringOrNil matchesRegex: 'v\d+\.\d+\.\d+')
		ifFalse: [ ^ {aStringOrNil , ' is not a release tag of the shape v1.2.3'} ].
	(self tag: aStringOrNil isAtLeast: self oldestSupportedTag)
		ifFalse: [ ^ {aStringOrNil , ' is older than ' , self oldestSupportedTag
					, ', the oldest GT release the workbench supports'} ].
	^ #()
]

{ #category : 'instance creation' }
GtLReleaseImageSource class >> tag: aString [
	"A fixed tag; the one way to name one (GtLReleaseImageSource>>#tag:)."

	^ self new tag: aString
]

{ #category : 'comparing' }
GtLReleaseImageSource class >> tag: aTag isAtLeast: anOtherTag [
	"true or false; nil when one of the tags is not of the shape v1.2.3."

	| theMine theOthers |
	theMine := (self versionNumbersOfTag: aTag) ifNil: [ ^ nil ].
	theOthers := (self versionNumbersOfTag: anOtherTag) ifNil: [ ^ nil ].
	1
		to: (theMine size max: theOthers size)
		do: [ :anIndex | 
			| aMine anOther |
			aMine := theMine at: anIndex ifAbsent: [ 0 ].
			anOther := theOthers at: anIndex ifAbsent: [ 0 ].
			aMine = anOther ifFalse: [ ^ aMine > anOther ] ].
	^ true
]

{ #category : 'form' }
GtLReleaseImageSource class >> useFormText: aString in: aRequest [
	aRequest useTypedRelease: aString
]

{ #category : 'comparing' }
GtLReleaseImageSource class >> versionNumbersOfTag: aString [
	"v1.1.721 -> #(1 1 721); nil for a tag of another shape."

	| theParts |
	theParts := ((aString beginsWith: 'v')
			ifTrue: [ aString allButFirst ]
			ifFalse: [ aString ]) substrings: '.'.
	(theParts notEmpty
		and: [ theParts allSatisfy: [ :each | each notEmpty and: [ each isAllDigits ] ] ])
		ifFalse: [ ^ nil ].
	^ theParts collect: [ :each | each asInteger ]
]

{ #category : 'provisioning' }
GtLReleaseImageSource >> addProvisioningActionsTo: aPlan from: aFacts planner: aPlanner [
	"The two steps of a release: its download into the release cache (downloads/, shared by every work session, verified against the checksum published beside the asset), then its unpack; a release records no version step of its own (its tag is its version)."

	| aWorkbench |
	aWorkbench := aFacts target workSession workbench.
	(aPlanner
		add: (GtLDownloadAction
				url: (self assetUrlIn: aWorkbench)
				checksumUrl: (self assetUrlIn: aWorkbench) , '.sha256'
				file: (aWorkbench locationOf: (self cachedZipIn: aWorkbench)))
		to: aPlan
		from: aFacts)
		intent: 'downloads the release and checks its sha256, or reuses the download'.
	aPlanner
		add: (GtLUnpackReleaseAction label: 'Unpack release' imageSource: self)
		to: aPlan
		from: aFacts
]

{ #category : 'code policy' }
GtLReleaseImageSource >> agentImageCodeIn: aWorkbench [
	"A release carries the workbench code from the settings' first release with the workbench on; without that setting the workbench image knows only what its own GT tells (GtLWorkbenchImageGtBase), and with tags that do not compare it does not know. The version of the code is known only once the image has started."

	| aTag aFirst |
	aTag := tag ifNil: [ self choice tagIn: aWorkbench ].
	aTag
		ifNil: [ ^ GtLAgentImageCode unknown: 'the release tag is not resolved yet' ].
	aFirst := aWorkbench settings firstReleaseWithWorkbench
			ifNil: [ ^ aWorkbench system workbenchImageGtBase agentImageCodeOfRelease: aTag ].
	^ (self class tag: aTag isAtLeast: aFirst)
		ifNil: [ GtLAgentImageCode
				unknown: 'the tags ' , aTag , ' and ' , aFirst
						, ' (setting First GT release with the workbench) cannot be compared' ]
		ifNotNil: [ :isAtLeast | 
			isAtLeast
				ifTrue: [ GtLAgentImageCode
						version: nil
						origin: 'GT release ' , aTag , ' is not older than ' , aFirst
								, ', the first release with the workbench in the settings' ]
				ifFalse: [ GtLAgentImageCode
						none: 'GT release ' , aTag , ' is older than ' , aFirst
								, ', the first release with the workbench in the settings' ] ]
]

{ #category : 'accessing' }
GtLReleaseImageSource >> assetNameIn: aWorkbench [
	^ 'GlamorousToolkit-' , (self releasePlatformIn: aWorkbench) , '-' , tag
		, '.zip'
]

{ #category : 'accessing' }
GtLReleaseImageSource >> assetUrlIn: aWorkbench [
	^ 'https://github.com/feenkcom/gtoolkit/releases/download/' , tag , '/'
		, (self assetNameIn: aWorkbench)
]

{ #category : 'accessing' }
GtLReleaseImageSource >> buildKind [
	^ 'release'
]

{ #category : 'provisioning' }
GtLReleaseImageSource >> cachedZipIn: aWorkbench [
	^ aWorkbench layout downloadsDirectory / (self assetNameIn: aWorkbench)
]

{ #category : 'resolving' }
GtLReleaseImageSource >> captionIn: aWorkbench [
	"Which tag Create takes now and where it is known from, for listProfiles; the New session form has my resolved copy already (captionOfResolved:in:)."

	^ self
		captionOfResolved: (self copy
				resolveIn: aWorkbench;
				yourself)
		in: aWorkbench
]

{ #category : 'resolving' }
GtLReleaseImageSource >> captionOfResolved: aResolvedSource in: aWorkbench [
	"aResolvedSource is my copy resolved (GtLWorkSessionRequest>>#resolvedImageSource)."

	^ self choice
		captionOfTag: aResolvedSource tag
		origin: aResolvedSource origin
		in: aWorkbench
]

{ #category : 'accessing' }
GtLReleaseImageSource >> choice [
	"Which release I download (GtLReleaseChoice). A source that names none follows the workbench setting."

	^ choice ifNil: [ GtLReleaseChoice workbenchSetting ]
]

{ #category : 'form' }
GtLReleaseImageSource >> formCaption [
	^ 'Which release'
]

{ #category : 'form' }
GtLReleaseImageSource >> formChoice [
	^ #release
]

{ #category : 'form' }
GtLReleaseImageSource >> formText [
	^ tag ifNil: [ '' ]
]

{ #category : 'accessing' }
GtLReleaseImageSource >> label [
	"A resolved latest that fell back to this workbench image's release says so."

	| aRule |
	self choice isFixedTag
		ifTrue: [ ^ tag ifNil: [ 'GT release' ] ifNotNil: [ 'GT release ' , tag ] ].
	aRule := (self choice isLatest and: [ origin = #workbenchImage ])
			ifTrue: [ 'this workbench image''s: the latest is not known' ]
			ifFalse: [ self choice label ].
	^ tag
		ifNil: [ 'GT release (' , aRule , ')' ]
		ifNotNil: [ 'GT release ' , tag , ' (' , aRule , ')' ]
]

{ #category : 'validating' }
GtLReleaseImageSource >> notesFor: aRequest [
	^ self choice notesIn: aRequest workbench
]

{ #category : 'accessing' }
GtLReleaseImageSource >> origin [
	"Where my tag is known from, once there is one: #typed (the New session form's box), #accepted (the tag the form showed when Fixed tag was chosen), #named (the request otherwise names it: its profile, a script, launchWorkSession), #spec (a spec that recorded none), #setting (the workbench setting names it), #github (the look-up of the latest release) or #workbenchImage (this workbench image's release)."

	^ origin
]

{ #category : 'validating' }
GtLReleaseImageSource >> problemsFor: aRequest [
	"A profile's template, asked without a request, resolves its tag only in a request; a request's spec is resolved (GtLWorkSessionRequest>>#spec), so a tag still missing is unknown, or not named yet for a fixed tag."

	tag
		ifNil: [ self choice isFixedTag ifTrue: [ ^ self class problemsOfTag: nil ].
			^ aRequest isNil
				ifTrue: [ #() ]
				ifFalse: [ {GtLReleaseChoice nothingKnownText} ] ].
	^ self class problemsOfTag: tag
]

{ #category : 'converting' }
GtLReleaseImageSource >> readSpecParameters: aDictionary [
	"A spec without follows names a fixed tag, known from the spec."

	tag := aDictionary at: 'tag' ifAbsent: [ nil ].
	releasePlatform := aDictionary at: 'platform' ifAbsent: [ nil ].
	choice := GtLReleaseChoice
			fromSpecKind: (aDictionary at: 'follows' ifAbsent: [ nil ])
			tag: tag.
	origin := (aDictionary at: 'knownFrom' ifAbsent: [ nil ])
			ifNil: [ tag ifNotNil: [ #spec ] ]
			ifNotNil: [ :aString | aString asSymbol ]
]

{ #category : 'accessing' }
GtLReleaseImageSource >> releasePlatform [
	"The platform part of the release asset's name this spec names (MacOS-aarch64), or nil: the one of the workbench image's host (GtLInstallationLayout>>releasePlatformName)."

	^ releasePlatform
]

{ #category : 'accessing' }
GtLReleaseImageSource >> releasePlatform: aStringOrNil [
	releasePlatform := aStringOrNil
]

{ #category : 'accessing' }
GtLReleaseImageSource >> releasePlatformIn: aWorkbench [
	^ releasePlatform ifNil: [ aWorkbench system host layout releasePlatformName ]
]

{ #category : 'resolving' }
GtLReleaseImageSource >> resolveIn: aWorkbench [
	"Names the tag my choice gives now and where it is known from, as the spec of a new work session records them; a fixed tag of my own keeps its origin. Only a spec's own copy is resolved (GtLWorkSessionRequest>>#spec): a draft keeps its rule."

	self choice isFixedTag ifTrue: [ ^ self ].
	self choice
		resolveIn: aWorkbench
		do: [ :aTag :anOrigin | 
			tag := aTag.
			origin := anOrigin ].
	choice := self choice effectiveIn: aWorkbench
]

{ #category : 'initialization' }
GtLReleaseImageSource >> setChoice: aReleaseChoice [
	choice := aReleaseChoice.
	tag := aReleaseChoice tag.
	origin := tag ifNotNil: [ #named ]
]

{ #category : 'initialization' }
GtLReleaseImageSource >> setOrigin: anOrigin [
	tag ifNotNil: [ origin := anOrigin ]
]

{ #category : 'accessing' }
GtLReleaseImageSource >> tag [
	^ tag
]

{ #category : 'accessing' }
GtLReleaseImageSource >> tag: aString [
	"Names a fixed tag, the one way to: a rule's tag is only set by resolveIn:."

	self setChoice: (GtLReleaseChoice tag: aString)
]

{ #category : 'accessing' }
GtLReleaseImageSource >> version [
	^ tag
]

{ #category : 'converting' }
GtLReleaseImageSource >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'tag' put: tag.
	aDictionary at: 'follows' put: self choice specKind.
	origin ifNotNil: [ aDictionary at: 'knownFrom' put: origin asString ].
	releasePlatform
		ifNotNil: [ :aPlatform | aDictionary at: 'platform' put: aPlatform ]
]
