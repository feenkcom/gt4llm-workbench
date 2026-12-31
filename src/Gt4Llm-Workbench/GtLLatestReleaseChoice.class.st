"
I am the rule of a GT release that takes the latest release on GitHub ({{gtClass:GtLLatestGtRelease}}), and this workbench image's release while the latest is not known.
"
Class {
	#name : 'GtLLatestReleaseChoice',
	#superclass : 'GtLReleaseChoice',
	#category : 'Gt4Llm-Workbench-Image',
	#package : 'Gt4Llm-Workbench',
	#tag : 'Image'
}

{ #category : 'kinds' }
GtLLatestReleaseChoice class >> formLabel [
	^ 'Latest release'
]

{ #category : 'kinds' }
GtLLatestReleaseChoice class >> key [
	^ #latest
]

{ #category : 'kinds' }
GtLLatestReleaseChoice class >> textNames [
	^ #('latest')
]

{ #category : 'testing' }
GtLLatestReleaseChoice >> isLatest [
	^ true
]

{ #category : 'printing' }
GtLLatestReleaseChoice >> label [
	^ 'latest'
]

{ #category : 'resolving' }
GtLLatestReleaseChoice >> resolveIn: aWorkbench do: aBlock [
	"The tag the look-up found on GitHub, and while there is none this workbench image's release."

	aWorkbench system latestGtRelease tag
		ifNotNil: [ :aTag | ^ aBlock value: aTag value: #github ].
	^ self workbenchImageReleaseIn: aWorkbench do: aBlock
]
