"
I am the example launcher's image controller for an image that keeps no installation lock, as a work session's image without an installation of its own.

I answer no installation lock ({{gtMethod:GtLImageController>>#installationLock}}); the rest is {{gtClass:GtLExampleLauncherImageController}}'s. {{gtMethod:GtLLauncherExamples>>#aStartWithoutAnInstallationLockFailsWhenItsImageProcessEndsAtOnce}} uses me.
"
Class {
	#name : 'GtLExampleUnlockedLauncherImageController',
	#superclass : 'GtLExampleLauncherImageController',
	#category : 'Gt4Llm-Operations-Images-Examples-Support',
	#package : 'Gt4Llm-Operations-Images-Examples',
	#tag : 'Support'
}

{ #category : 'accessing' }
GtLExampleUnlockedLauncherImageController >> installationLock [
	^ nil
]
