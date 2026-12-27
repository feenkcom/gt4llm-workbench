"
I am a lifecycle hook of a copy of an installation: my actions run before anything is copied, such as releasing the file locks of helper processes left in the installation.

A copy image source keeps its pre-copy hooks in its own record ({{gtMethod:GtLCopyInstallationImageSource>>#addPreCopyHook:}}), persisted in their own role, preCopyHook. They answer their actions at #beforeCopy ({{gtMethod:GtLLifecycleHook>>#actionsAt:for:}}), before the spec's lifecycle hooks do ({{gtMethod:GtLWorkSessionPlanner>>#beforeCopyActionsOf:from:}}); a plan shown before they changed is stale, since the planner reads them as a fact. A client subclasses me; {{gtClass:GtLBlockPreCopyHook}} is a hook given as a block.
"
Class {
	#name : 'GtLPreCopyHook',
	#superclass : 'GtLLifecycleHook',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'testing' }
GtLPreCopyHook class >> isAbstract [
	^ self == GtLPreCopyHook
]

{ #category : 'persistence' }
GtLPreCopyHook class >> jsonRole [
	^ #preCopyHook
]
