"
I am the agent folder policy that creates a new folder under the workbench's agents/ folder, named like the work session. A folder name the user gave is refused when its agent folder exists already, also in another case or spelling that Claude takes for the same project.
"
Class {
	#name : 'GtLNewAgentFolderPolicy',
	#superclass : 'GtLAgentFolderPolicy',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'persistence' }
GtLNewAgentFolderPolicy class >> jsonType [
	^ 'new'
]

{ #category : 'resolving' }
GtLNewAgentFolderPolicy >> folderFor: aSessionDirectory layout: aLayout [
	^ aLayout agentsDirectory / aSessionDirectory basename
]

{ #category : 'form' }
GtLNewAgentFolderPolicy >> formChoice [
	^ #newFolder
]

{ #category : 'accessing' }
GtLNewAgentFolderPolicy >> label [
	^ 'new folder under agents/'
]

{ #category : 'validating' }
GtLNewAgentFolderPolicy >> problemsFor: aRequestOrNil [
	"An agent folder that outlived its work session (Delete keeps it) would share its Claude conversations with the new one: the user chooses it as Existing folder instead. Only a folder name the user gave is known before Create."

	| aName aLayout |
	aRequestOrNil ifNil: [ ^ #() ].
	aRequestOrNil hasAgent ifFalse: [ ^ #() ].
	aName := aRequestOrNil namingPolicy folderName ifNil: [ ^ #() ].
	aLayout := aRequestOrNil workbench layout.
	^ (aLayout
		folderLike: (self folderFor: aLayout sessionsDirectory / aName layout: aLayout)
		for: aRequestOrNil)
		ifNil: [ #() ]
		ifNotNil: [ :aFolder | 
			{'an agent folder agents/' , aFolder basename
					, ' exists: choose Existing folder to use it, or another name'} ]
]
