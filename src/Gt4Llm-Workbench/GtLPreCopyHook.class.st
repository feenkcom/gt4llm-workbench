"
I am a step a profile runs before an installation is copied, such as releasing file locks of leftover helper processes. Clients subclass me; I am persisted in the spec with the copy source.
"
Class {
	#name : 'GtLPreCopyHook',
	#superclass : 'GtLWorkbenchStrategy',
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

{ #category : 'provisioning' }
GtLPreCopyHook >> addStepsTo: anOperation for: aWorkSession copying: aCopySource [
	"aCopySource answers the installation being copied: sourceDirectoryFor: aWorkSession."

	self subclassResponsibility
]
