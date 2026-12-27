Extension { #name : 'GtLAgentFolder' }

{ #category : '*Gt4Llm-Workbench' }
GtLAgentFolder >> prepareFor: aWorkSession [
	"Starts from the manifest on disk: another work session on the folder may have saved it since this one read it. The agent image writes the workbench's configuration into it at every start, from what the workbench image rendered."

	| isNew |
	self rereadManifest.
	isNew := directory exists not.
	aWorkSession environment host ensureFolder: directory.
	isNew ifTrue: [ self manifest at: 'createdByWorkbench' put: true ].
	(isNew not and: [ self configurationOwnerRecord notNil ])
		ifTrue: [ ^ 'reused, configured by ' , self configurationOwner ].
	self beConfiguredBy: aWorkSession spec.
	self saveManifest.
	^ (isNew ifTrue: [ 'created' ] ifFalse: [ 'kept the existing folder' ])
		, ': the agent image writes the configuration at every start'
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentFolder >> removeWorkbenchFilesFor: aWorkSession [
	"For a user's own folder after the last delete, from the manifest read at the guards: the keys and list elements the configuration owns in Claude settings files go unless the user changed them (a settings file that cannot be read keeps them, and the rest goes on), every group and agent image record loses what it owns, files the configuration wrote and the user did not change go, then the manifests. A settings file the workbench created goes when it ends empty, whichever writer empties it. Answers the relative paths touched, and what was kept because it could not be read."

	| theTouched aConfiguration |
	theTouched := OrderedCollection new.
	aConfiguration := self configuration.
	[ (aConfiguration claudeSettings apply: #() restoringRemoved: false)
		do: [ :each | theTouched add: each path ] ]
		on: Error
		do: [ :anError | theTouched add: 'kept its Claude settings keys (' , anError messageText , ')' ].
	self groupNames
		do: [ :aName | 
			[ theTouched addAll: (self groupNamed: aName) removeOwnedFiles ]
				on: Error
				do: [ :anError | theTouched add: 'kept the files of ' , aName , ' (' , anError messageText , ')' ] ].
	(self imageManifest readOnlyProblem
		ifNil: [ self imageRecords ]
		ifNotNil: [ :aProblem | 
			theTouched add: 'kept what the agent images wrote (' , aProblem , ')'.
			#() ])
		do: [ :aRecord | 
			[ theTouched addAll: aRecord removeOwnedFiles ]
				on: Error
				do: [ :anError | 
					theTouched
						add: 'kept the files of ' , aRecord writtenByText , ' (' , anError messageText , ')' ] ].
	(self imageManifest exists and: [ self imageManifest readOnlyProblem isNil ])
		ifTrue: [ aWorkSession environment host deleteTree: self imageManifest file.
			theTouched add: GtLImageAgentFolderRecord fileName ].
	aConfiguration ownedFiles copy
		keysAndValuesDo: [ :aPath :aDigest | 
			| aFile |
			aFile := directory resolveString: aPath.
			(aDigest ~= 'merged'
				and: [ aFile exists and: [ (GtLAtomicFile digestOf: aFile contents) = aDigest ] ])
				ifTrue: [ aWorkSession environment host deleteTree: aFile.
					theTouched add: aPath ] ].
	aWorkSession environment host deleteTree: self manifestFile.
	self rereadManifest.
	theTouched add: self manifestFile basename.
	^ theTouched asSet asArray
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentFolder >> renderedContentsOf: theParts for: anAgentKind in: aDatabase [
	"Relative path -> contents of the files theParts write, rendered into a scratch folder next to me, on the same file system, so sources resolve as they would here; an instructions page is read again. The instructions are written first (GtLAgentConfigurationPart class>>inWritingOrder:)."

	| aScratch aScratchFolder |
	aScratch := directory parent
			/ ('.' , directory basename , '.render-' , UUID new asString36).
	^ [ aScratchFolder := GtLAgentFolder directory: aScratch ensureCreateDirectory.
	(GtLAgentConfigurationPart inWritingOrder: theParts asArray)
		do: [ :each | (each resolvedIn: aDatabase) writeTo: aScratchFolder for: anAgentKind ].
	aScratchFolder ownedFiles keys
		inject: OrderedDictionary new
		into: [ :aDictionary :aPath | 
			aDictionary
				at: aPath put: (aScratch resolveString: aPath) contents;
				yourself ] ] ensure: [ aScratch ensureDeleteAll ]
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentFolder >> sourceReferenceTo: aPath [
	"A file a configuration part copies into me (GtLCopiedFilesPart), on my own file system."

	^ directory fileSystem referenceTo: aPath
]

{ #category : '*Gt4Llm-Workbench' }
GtLAgentFolder >> trustWith: aWorkSession [
	| aMessage |
	aMessage := [ aWorkSession spec agentKind trust: directory in: aWorkSession ]
			on: Error
			do: [ :anError | ^ 'trust not added (best effort): ' , anError messageText ].
	aMessage = 'trusted'
		ifTrue: [ self updateManifest: [ self manifest at: 'trustAdded' put: true ] ].
	^ aMessage
]
