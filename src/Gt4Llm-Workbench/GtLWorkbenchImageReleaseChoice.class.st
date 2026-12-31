"
I am the rule of a GT release that takes the release of this workbench image's GT ({{gtClass:GtLWorkbenchImageGtBase}}), unknown for a GT that knows no release.
"
Class {
	#name : 'GtLWorkbenchImageReleaseChoice',
	#superclass : 'GtLReleaseChoice',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'kinds' }
GtLWorkbenchImageReleaseChoice class >> formLabel [
	^ 'This workbench image''s'
]

{ #category : 'kinds' }
GtLWorkbenchImageReleaseChoice class >> key [
	^ #workbenchImage
]

{ #category : 'kinds' }
GtLWorkbenchImageReleaseChoice class >> textNames [
	^ #('workbenchimage' 'workbench image')
]

{ #category : 'printing' }
GtLWorkbenchImageReleaseChoice >> label [
	^ 'this workbench image''s'
]

{ #category : 'resolving' }
GtLWorkbenchImageReleaseChoice >> resolveIn: aWorkbench do: aBlock [
	^ self workbenchImageReleaseIn: aWorkbench do: aBlock
]
