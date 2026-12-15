"
I install a GT release from GitHub (feenkcom/gtoolkit): the zip is downloaded once into downloads/ with curl (single flight, temp name then rename, checksum checked when published), then unpacked into the work session's image/ folder.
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
GtLReleaseImageSource class >> formDefaultText [
	^ GtLWorkbenchProfile defaultReleaseTag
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

{ #category : 'constants' }
GtLReleaseImageSource class >> unpackTimeout [
	^ 10 minutes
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

{ #category : 'steps' }
GtLReleaseImageSource >> addProvisioningStepsTo: anOperation for: aWorkSession [
	(anOperation
		addStep: 'Download ' , (self assetNameIn: aWorkSession workbench)
		do: [ :aStep | self ensureDownloadedFor: aWorkSession step: aStep ])
		intent: 'downloads the release and checks its sha256, or reuses the download'.
	(anOperation
		addStep: 'Unpack release'
		do: [ :aStep | self unpackFor: aWorkSession step: aStep ])
		intent: 'unpacks the release into the installation folder'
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

{ #category : 'code sync' }
GtLReleaseImageSource >> carriesTheWorkbenchIn: aWorkbench [
	^ (self sessionImageCodeIn: aWorkbench) isKnownWithWorkbenchCode
]

{ #category : 'code sync' }
GtLReleaseImageSource >> defaultAgentConfigurationSourceIn: aWorkbench [
	"A release with the workbench writes the agent folder with its own code, at every start."

	^ (self carriesTheWorkbenchIn: aWorkbench)
		ifTrue: [ GtLSessionImageAgentConfigurationSource new ]
		ifFalse: [ super defaultAgentConfigurationSourceIn: aWorkbench ]
]

{ #category : 'provisioning' }
GtLReleaseImageSource >> downloadIn: aWorkbench [
	^ GtLCachedDownload
		url: (self assetUrlIn: aWorkbench)
		file: (self cachedZipIn: aWorkbench)
]

{ #category : 'provisioning' }
GtLReleaseImageSource >> ensureDownloadedFor: aWorkSession step: aStep [
	(self downloadIn: aWorkSession workbench) ensureFor: aWorkSession step: aStep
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
	"The platform part of the release asset's name this spec names (MacOS-aarch64), or nil: the platform of the manager (GtLPlatform>>releasePlatformName)."

	^ releasePlatform
]

{ #category : 'accessing' }
GtLReleaseImageSource >> releasePlatform: aStringOrNil [
	releasePlatform := aStringOrNil
]

{ #category : 'accessing' }
GtLReleaseImageSource >> releasePlatformIn: aWorkbench [
	^ releasePlatform
		ifNil: [ aWorkbench environment platform releasePlatformName ]
]

{ #category : 'code sync' }
GtLReleaseImageSource >> sessionImageCodeIn: aWorkbench [
	"A release carries the workbench code from the settings' first release with the workbench on; without that setting the manager knows only what its own GT tells (GtLManagerGtBase), and with tags that do not compare it does not know. The version of the code is known only once the image has started."

	| aFirst |
	tag
		ifNil: [ ^ GtLSessionImageCode unknown: 'the release tag is not resolved yet' ].
	aFirst := aWorkbench settings firstReleaseWithWorkbench
			ifNil: [ ^ aWorkbench environment managerGtBase sessionImageCodeOfRelease: tag ].
	^ (self class tag: tag isAtLeast: aFirst)
		ifNil: [ GtLSessionImageCode
				unknown: 'the tags ' , tag , ' and ' , aFirst
						, ' (setting First GT release with the workbench) cannot be compared' ]
		ifNotNil: [ :isAtLeast | 
			isAtLeast
				ifTrue: [ GtLSessionImageCode
						version: nil
						origin: 'GT release ' , tag , ' is not older than ' , aFirst
								, ', the first release with the workbench (setting)' ]
				ifFalse: [ GtLSessionImageCode
						none: 'GT release ' , tag , ' is older than ' , aFirst
								, ', the first release with the workbench (setting)' ] ]
]

{ #category : 'accessing' }
GtLReleaseImageSource >> tag [
	^ tag
]

{ #category : 'accessing' }
GtLReleaseImageSource >> tag: aString [
	tag := aString
]

{ #category : 'provisioning' }
GtLReleaseImageSource >> unpackFor: aWorkSession step: anOperationStep [
	| anImageDirectory anExitCode |
	anImageDirectory := aWorkSession installation directory.
	anImageDirectory ensureCreateDirectory.
	anExitCode := anOperationStep
			runLong: (GtLCommand
					executable: '/usr/bin/ditto'
					arguments: {'-x'.
							'-k'.
							(self cachedZipIn: aWorkSession workbench) fullName.
							anImageDirectory fullName})
			exitCodeFile: aWorkSession directory / 'logs' / 'unpack.exit'
			timeout: self class unpackTimeout
			progress: [  ].
	anExitCode = 0
		ifFalse: [ self error: 'unpacking failed with exit code ' , anExitCode printString ].
	anOperationStep message: 'unpacked into ' , anImageDirectory fullName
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
