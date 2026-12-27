"
I am an Iceberg repository for examples: a name, the folder of its checkout and the packages Iceberg would say it holds.

I stand for an `IceRepository` of the image's registry, with only what code needs to find a checkout by a package it holds ({{gtMethod:GtLFakeIcebergRepository>>#includesPackageNamed:}}, {{gtMethod:GtLFakeIcebergRepository>>#location}}). Such code takes a collection of repositories instead of `IceRepository registry`, as {{gtMethod:GtLWorkbenchLepiterRegistration class>>#inRepositories:logicalDatabase:imageDirectory:}} does, so an example gives it a checkout in a temporary folder. Make me with {{gtMethod:GtLFakeIcebergRepository class>>#named:location:packageNames:}}. Used by {{gtMethod:GtLWorkbenchRepositoryExamples>>#repositoriesWith:in:}} and by the requirements examples.
"
Class {
	#name : 'GtLFakeIcebergRepository',
	#superclass : 'Object',
	#instVars : [
		'name',
		'location',
		'packageNames'
	],
	#category : 'Gt4Llm-Workbench-Examples-Support',
	#package : 'Gt4Llm-Workbench-Examples',
	#tag : 'Support'
}

{ #category : 'instance creation' }
GtLFakeIcebergRepository class >> named: aName location: aDirectory packageNames: theNames [
	^ self new
		setName: aName
		location: aDirectory
		packageNames: theNames
]

{ #category : 'testing' }
GtLFakeIcebergRepository >> includesPackageNamed: aName [
	^ packageNames includes: aName
]

{ #category : 'accessing' }
GtLFakeIcebergRepository >> location [
	^ location
]

{ #category : 'accessing' }
GtLFakeIcebergRepository >> name [
	^ name
]

{ #category : 'printing' }
GtLFakeIcebergRepository >> printOn: aStream [
	aStream
		nextPutAll: 'Fake Iceberg repository ';
		nextPutAll: name
]

{ #category : 'initialization' }
GtLFakeIcebergRepository >> setName: aName location: aDirectory packageNames: theNames [
	name := aName.
	location := aDirectory.
	packageNames := theNames
]
