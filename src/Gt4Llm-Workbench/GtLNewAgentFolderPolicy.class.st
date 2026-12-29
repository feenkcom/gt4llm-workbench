"
I am the agent folder policy that creates a new folder for the agent under the root's `agents/`, named like the work session; I am the default.

A Delete keeps my folder, with its transcripts, unless it is Delete with agent folder. So that a new work session never shares the conversations of a folder left by an earlier one, a folder name the user gives is refused when its agent folder exists already, also under a name that differs only in case or that Claude Code takes for the same project ({{gtMethod:GtLNewAgentFolderPolicy>>#problemsFor:}}); to use such a folder, the user chooses an existing folder ({{gtClass:GtLExistingAgentFolderPolicy}}).
"
Class {
	#name : 'GtLNewAgentFolderPolicy',
	#superclass : 'GtLAgentFolderPolicy',
	#category : 'Gt4Llm-Workbench-Model',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Model'
}

{ #category : 'form' }
GtLNewAgentFolderPolicy class >> formLabel [
	<gtLWorkbenchFormChoice: 10>
	^ 'New folder'
]

{ #category : 'persistence' }
GtLNewAgentFolderPolicy class >> jsonType [
	^ 'new'
]

{ #category : 'form' }
GtLNewAgentFolderPolicy class >> useFormText: aString in: aRequest [
	aRequest useNewAgentFolder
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

{ #category : 'form' }
GtLNewAgentFolderPolicy >> summaryText [
	^ 'new folder'
]
