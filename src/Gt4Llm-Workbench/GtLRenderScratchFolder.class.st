"
I am the agent folder that the workbench image renders the configuration parts into: a scratch folder on a memory file system.

The configuration parts write into me as into a real agent folder ({{gtMethod:GtLAgentConfigurationRenderer>>#partContributionsIn:}}), at the path of the session's scratch folder so that their texts name the folder as they would, and what they wrote becomes the contributions the agent image writes. A render therefore writes nothing on disk, also for a check or a read-only workbench image. A file a part copies is read from the work session's file system, not from mine ({{gtMethod:GtLRenderScratchFolder>>#sourceReferenceTo:}}).
"
Class {
	#name : 'GtLRenderScratchFolder',
	#superclass : 'GtLAgentFolder',
	#instVars : [
		'sourceFileSystem'
	],
	#category : 'Gt4Llm-Workbench-Agent',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Agent'
}

{ #category : 'instance creation' }
GtLRenderScratchFolder class >> directory: aDirectory sourceFileSystem: aFileSystem [
	^ (self directory: aDirectory) setSourceFileSystem: aFileSystem
]

{ #category : 'initialization' }
GtLRenderScratchFolder >> setSourceFileSystem: aFileSystem [
	sourceFileSystem := aFileSystem
]

{ #category : 'accessing' }
GtLRenderScratchFolder >> sourceReferenceTo: aPath [
	"A file a configuration part copies, on the work session's file system, not on mine."

	^ sourceFileSystem referenceTo: aPath
]
