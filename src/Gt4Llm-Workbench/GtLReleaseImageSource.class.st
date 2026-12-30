"
I am an image source that installs a GT release of feenkcom/gtoolkit from GitHub, named by its tag.

My plan fragment has two steps ({{gtMethod:GtLReleaseImageSource>>#addProvisioningActionsTo:from:planner:}}): the download of the release's zip into the release cache `downloads/` of the root, which all work sessions share ({{gtClass:GtLDownloadAction}}: one download at a time, checked against the sha256 published beside the asset, reused when it is there), then its unpack into the installation folder ({{gtClass:GtLUnpackReleaseAction}}). My tag is the installation's version, so I need no step that records it.

Whether the release carries the workbench code is judged from its tag against the setting First GT release with the workbench ({{gtMethod:GtLReleaseImageSource>>#agentImageCodeIn:}}). My persisted type is release; a request without a resolved tag is a problem.
"
Class {
	#name : 'GtLReleaseImageSource',
	#superclass : 'GtLImageSource',
	#instVars : [
		'tag',
		'releasePlatform'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'form' }
GtLReleaseImageSource class >> formDefaultTextIn: aWorkbench [
	"The latest release aWorkbench knows; empty, which is a problem of the request, while it knows none."

	^ aWorkbench system latestGtRelease tag ifNil: [ '' ]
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

{ #category : 'instance creation' }
GtLReleaseImageSource class >> tag: aString [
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
	aRequest useReleaseImage: aString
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

	| aFirst |
	tag
		ifNil: [ ^ GtLAgentImageCode unknown: 'the release tag is not resolved yet' ].
	aFirst := aWorkbench settings firstReleaseWithWorkbench
			ifNil: [ ^ aWorkbench system workbenchImageGtBase agentImageCodeOfRelease: tag ].
	^ (self class tag: tag isAtLeast: aFirst)
		ifNil: [ GtLAgentImageCode
				unknown: 'the tags ' , tag , ' and ' , aFirst
						, ' (setting First GT release with the workbench) cannot be compared' ]
		ifNotNil: [ :isAtLeast | 
			isAtLeast
				ifTrue: [ GtLAgentImageCode
						version: nil
						origin: 'GT release ' , tag , ' is not older than ' , aFirst
								, ', the first release with the workbench in the settings' ]
				ifFalse: [ GtLAgentImageCode
						none: 'GT release ' , tag , ' is older than ' , aFirst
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

{ #category : 'form' }
GtLReleaseImageSource >> formCaption [
	^ 'Release tag'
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
	^ 'GT release ' , (tag ifNil: [ 'latest' ])
]

{ #category : 'validating' }
GtLReleaseImageSource >> problemsFor: aRequest [
	tag ifNil: [ ^ {'the release tag is not resolved'} ].
	^ #()
]

{ #category : 'converting' }
GtLReleaseImageSource >> readSpecParameters: aDictionary [
	tag := aDictionary at: 'tag' ifAbsent: [ nil ].
	releasePlatform := aDictionary at: 'platform' ifAbsent: [ nil ]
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

{ #category : 'accessing' }
GtLReleaseImageSource >> tag [
	^ tag
]

{ #category : 'accessing' }
GtLReleaseImageSource >> tag: aString [
	tag := aString
]

{ #category : 'accessing' }
GtLReleaseImageSource >> version [
	^ tag
]

{ #category : 'converting' }
GtLReleaseImageSource >> writeSpecParametersTo: aDictionary [
	aDictionary at: 'tag' put: tag.
	releasePlatform
		ifNotNil: [ :aPlatform | aDictionary at: 'platform' put: aPlatform ]
]
