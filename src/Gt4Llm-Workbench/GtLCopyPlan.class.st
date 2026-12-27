"
I am the plan of how an installation is copied: which of its entries are copied, linked to the source, linked file by file or skipped.

I am data of the copy image source ({{gtClass:GtLCopyInstallationImageSource}}), a typed record kept in its spec, so a profile or a client says how its installations are copied. I hold path patterns relative to the installation, with * wildcards:
- linked: shared on purpose with the source, such as the package cache, whose .mcz files never change;
- linked file by file: a tree of real folders with a link per file, for executables that find their files from where they are;
- skipped: logs, the lock of a running image, installer leftovers;
- copied: when given, only the entries they name are copied; otherwise every entry no other pattern names is.

A folder that holds a named entry is walked; the source's folder marker is never an entry ({{gtMethod:GtLCopyPlan>>#entriesFrom:leavingOut:}}, which answers {{gtClass:GtLCopyPlanEntry}}s). {{gtMethod:GtLCopyPlan class>>#plainGt}} is the plan of a plain GT installation: its git repositories are copied, so each image commits on its own. {{gtMethod:GtLCopyPlan>>#keptOnRefresh}} names the parts a Refresh or Update moves from the old image into the new one.
"
Class {
	#name : 'GtLCopyPlan',
	#superclass : 'GtLTypedRecord',
	#instVars : [
		'copied',
		'linked',
		'perFileLinked',
		'skipped',
		'keptOnRefresh'
	],
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'persistence' }
GtLCopyPlan class >> jsonRole [
	^ #copyPlan
]

{ #category : 'instance creation' }
GtLCopyPlan class >> plainGt [
	"Plain GT: the git repositories (pharo-local/iceberg) are copied so each image commits on its own; the package cache (immutable .mcz files) is shared; installer leftovers and logs are skipped. pharo-local/lepiter is copied: it only holds logical-database.properties, which every image rewrites at start (live check 18:53); the Lepiter database itself lives under {documents}, outside the installation."

	^ self new
		linked: #('pharo-local/package-cache');
		skipped: #('*.log' 'workbench.lock' 'seed-image' 'seed-image.zip' 'GlamorousToolkitApp-*.zip' 'load-*.st');
		yourself
]

{ #category : 'planning' }
GtLCopyPlan >> addEntriesOf: aDirectory prefix: aPrefix to: theEntries [
	(aDirectory children asSortedCollection: [ :a :b | a basename <= b basename ])
		do: [ :each | 
			| aPath aKind |
			aPath := aPrefix , each basename.
			aKind := self kindOf: aPath.
			(aKind = #walk and: [ each isDirectory ])
				ifTrue: [ self
						addEntriesOf: each
						prefix: aPath , '/'
						to: theEntries ]
				ifFalse: [ aKind = #skip
						ifFalse: [ theEntries
								add: (GtLCopyPlanEntry
										source: each
										relativePath: aPath
										kind: (aKind = #walk ifTrue: [ #copy ] ifFalse: [ aKind ])) ] ] ]
]

{ #category : 'planning' }
GtLCopyPlan >> containsANamedEntry: aRelativePath [
	^ copied , linked , perFileLinked , skipped
		anySatisfy: [ :each | each beginsWith: aRelativePath , '/' ]
]

{ #category : 'accessing' }
GtLCopyPlan >> copied: thePatterns [
	"When given, only the entries they name are copied; the others are skipped (explicit lists, as a client keeps them)."

	copied := thePatterns asArray
]

{ #category : 'planning' }
GtLCopyPlan >> entriesFrom: aSourceDirectory [
	^ self entriesFrom: aSourceDirectory leavingOut: #()
]

{ #category : 'planning' }
GtLCopyPlan >> entriesFrom: aSourceDirectory leavingOut: theRelativePaths [
	"The entries of aSourceDirectory with their kinds. The source's folder marker is none (a copy holds its own), and neither are theRelativePaths: the folders that hold them are walked, as for a named entry."

	| aPlan theEntries |
	aPlan := theRelativePaths isEmpty
			ifTrue: [ self ]
			ifFalse: [ self copy
					skipped: skipped , theRelativePaths;
					yourself ].
	theEntries := OrderedCollection new.
	aPlan
		addEntriesOf: aSourceDirectory
		prefix: ''
		to: theEntries.
	^ theEntries reject: [ :each | each relativePath = GtLFolderMarker fileName ]
]

{ #category : 'views' }
GtLCopyPlan >> gtPatternsFor: aView [
	<gtView>
	^ aView columnedList
		title: 'Patterns';
		question: 'Which entries of an installation does this plan copy, link, link file by file or skip, and which does Refresh keep?';
		priority: 10;
		items: [ (copied collect: [ :each | 'copied' -> each ])
				, (linked collect: [ :each | 'linked' -> each ])
				, (perFileLinked collect: [ :each | 'linked per file' -> each ])
				, (skipped collect: [ :each | 'skipped' -> each ])
				, (copied isEmpty ifTrue: [ {'copied' -> 'every other entry'} ] ifFalse: [ #() ])
				, (keptOnRefresh collect: [ :each | 'kept on refresh' -> each ]) ];
		column: 'How'
			text: [ :each | each key ]
			width: 120;
		column: 'Path pattern' text: [ :each | each value ]
]

{ #category : 'testing' }
GtLCopyPlan >> hasLinks [
	^ linked notEmpty or: [ perFileLinked notEmpty ]
]

{ #category : 'initialization' }
GtLCopyPlan >> initialize [
	super initialize.
	copied := #().
	linked := #().
	perFileLinked := #().
	skipped := #().
	keptOnRefresh := GtLImageSource plainGtKeptOnRefresh
]

{ #category : 'accessing' }
GtLCopyPlan >> keptOnRefresh [
	^ keptOnRefresh
]

{ #category : 'accessing' }
GtLCopyPlan >> keptOnRefresh: thePaths [
	keptOnRefresh := thePaths asArray
]

{ #category : 'planning' }
GtLCopyPlan >> kindOf: aRelativePath [
	(self patterns: skipped match: aRelativePath) ifTrue: [ ^ #skip ].
	(self patterns: linked match: aRelativePath) ifTrue: [ ^ #link ].
	(self patterns: perFileLinked match: aRelativePath) ifTrue: [ ^ #perFileLink ].
	(self containsANamedEntry: aRelativePath) ifTrue: [ ^ #walk ].
	(copied isEmpty or: [ self patterns: copied match: aRelativePath ])
		ifTrue: [ ^ #copy ].
	^ #skip
]

{ #category : 'accessing' }
GtLCopyPlan >> label [
	^ 'copy plan'
]

{ #category : 'accessing' }
GtLCopyPlan >> linked: thePatterns [
	linked := thePatterns asArray
]

{ #category : 'planning' }
GtLCopyPlan >> patterns: thePatterns match: aRelativePath [
	^ thePatterns anySatisfy: [ :each | each match: aRelativePath ]
]

{ #category : 'accessing' }
GtLCopyPlan >> perFileLinked: thePatterns [
	perFileLinked := thePatterns asArray
]

{ #category : 'spec' }
GtLCopyPlan >> readSpecParameters: aDictionary [
	copied := (aDictionary at: 'copied' ifAbsent: [ #() ]) asArray.
	linked := (aDictionary at: 'linked' ifAbsent: [ #() ]) asArray.
	perFileLinked := (aDictionary at: 'perFileLinked' ifAbsent: [ #() ]) asArray.
	skipped := (aDictionary at: 'skipped' ifAbsent: [ #() ]) asArray.
	keptOnRefresh := (aDictionary
			at: 'keptOnRefresh'
			ifAbsent: [ GtLImageSource plainGtKeptOnRefresh ]) asArray
]

{ #category : 'accessing' }
GtLCopyPlan >> skipped: thePatterns [
	skipped := thePatterns asArray
]

{ #category : 'spec' }
GtLCopyPlan >> writeSpecParametersTo: aDictionary [
	aDictionary
		at: 'copied' put: copied;
		at: 'linked' put: linked;
		at: 'perFileLinked' put: perFileLinked;
		at: 'skipped' put: skipped;
		at: 'keptOnRefresh' put: keptOnRefresh
]
