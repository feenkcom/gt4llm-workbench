"
I am the version of an installation as its files tell it: the release number of gtoolkit.yaml, the commit of its feenkcom/gtoolkit repository and the number of its git repositories.

I read files only, never git, so the version is known without running anything. A copy and a local build record me in the installation ({{gtClass:GtLRecordVersionAction}}); a local build of bleeding edge keeps the last release number in its yaml, so its version names both ({{gtMethod:GtLInstallationVersion>>#versionWith:}}). In a Refresh or Update the kept repositories are still in the image being replaced when the version is recorded, so I read them there ({{gtMethod:GtLInstallationVersion>>#readKept:from:}}). Make me with {{gtMethod:GtLInstallationVersion class>>#of:}}.
"
Class {
	#name : 'GtLInstallationVersion',
	#superclass : 'Object',
	#instVars : [
		'directory',
		'icebergDirectory'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'instance creation' }
GtLInstallationVersion class >> of: aDirectory [
	^ self new setDirectory: aDirectory
]

{ #category : 'accessing' }
GtLInstallationVersion >> commit [
	^ self commitOfRepository: self icebergDirectory / 'feenkcom' / 'gtoolkit'
]

{ #category : 'accessing' }
GtLInstallationVersion >> commitOfRepository: aRepositoryDirectory [
	| aGitDirectory aHead aReference |
	aGitDirectory := aRepositoryDirectory / '.git'.
	(aGitDirectory / 'HEAD') exists ifFalse: [ ^ nil ].
	aHead := (aGitDirectory / 'HEAD') contents trimBoth.
	(aHead beginsWith: 'ref: ') ifFalse: [ ^ aHead ].
	aReference := aHead allButFirst: 5.
	(aGitDirectory resolveString: aReference) exists
		ifTrue: [ ^ (aGitDirectory resolveString: aReference) contents trimBoth ].
	^ self packedReference: aReference in: aGitDirectory
]

{ #category : 'accessing' }
GtLInstallationVersion >> icebergDirectory [
	^ icebergDirectory ifNil: [ directory / 'pharo-local' / 'iceberg' ]
]

{ #category : 'accessing' }
GtLInstallationVersion >> packedReference: aReference in: aGitDirectory [
	(aGitDirectory / 'packed-refs') exists ifFalse: [ ^ nil ].
	^ ((aGitDirectory / 'packed-refs') contents lines
		detect: [ :each | each endsWith: ' ' , aReference ]
		ifNone: [ ^ nil ]) substrings first
]

{ #category : 'initialization' }
GtLInstallationVersion >> readKept: theRelativePaths from: anImageDirectory [
	"The parts that the swap of a Refresh or Update moves into my image from the image it replaces (theRelativePaths, GtLImageRefresh>>#keptPaths) are not in my folder before the swap: I read them where they are. The git repositories are read there when a kept path holds them."

	(theRelativePaths
		anySatisfy: [ :each | 
			each = 'pharo-local/iceberg'
				or: [ 'pharo-local/iceberg' beginsWith: each , '/' ] ])
		ifTrue: [ icebergDirectory := anImageDirectory / 'pharo-local' / 'iceberg' ]
]

{ #category : 'accessing' }
GtLInstallationVersion >> release [
	"The image_version block of gtoolkit.yaml: major, minor and patch on their own indented lines."

	| theLines aStart theNumbers |
	self yamlFile exists ifFalse: [ ^ nil ].
	theLines := self yamlFile contents lines.
	aStart := theLines findFirst: [ :each | each trimBoth = 'image_version:' ].
	aStart = 0 ifTrue: [ ^ nil ].
	theNumbers := #('major' 'minor' 'patch')
			collect: [ :aKey | 
				((theLines allButFirst: aStart)
					detect: [ :each | each trimBoth beginsWith: aKey , ':' ]
					ifNone: [ ^ nil ]) trimBoth allButFirst: aKey size + 1 ].
	^ 'v' , ('.' join: (theNumbers collect: [ :each | each trimBoth ]))
]

{ #category : 'accessing' }
GtLInstallationVersion >> repositoryCount [
	self icebergDirectory exists ifFalse: [ ^ 0 ].
	^ self icebergDirectory directories
		inject: 0
		into: [ :aSum :anOwner | aSum + anOwner directories size ]
]

{ #category : 'initialization' }
GtLInstallationVersion >> setDirectory: aDirectory [
	directory := aDirectory
]

{ #category : 'accessing' }
GtLInstallationVersion >> shortCommit [
	^ self commit
		ifNil: [ 'no commit' ]
		ifNotNil: [ :aCommit | aCommit first: (12 min: aCommit size) ]
]

{ #category : 'accessing' }
GtLInstallationVersion >> summary [
	^ (self versionWith: nil) , ', gtoolkit ' , self shortCommit , ', '
		, self repositoryCount printString , ' repositories'
]

{ #category : 'accessing' }
GtLInstallationVersion >> versionWith: aBuildVersion [
	"A local build of bleeding edge keeps the last release number in its yaml: the version names both."

	^ String
		streamContents: [ :aStream | 
			aStream nextPutAll: (self release ifNil: [ 'unknown release' ]).
			aBuildVersion
				ifNotNil: [ aStream
						nextPutAll: ' (';
						nextPutAll: aBuildVersion;
						nextPut: $) ] ]
]

{ #category : 'accessing' }
GtLInstallationVersion >> yamlFile [
	^ directory / 'gtoolkit.yaml'
]
