function ttDoSystemFile( file )                                            
    _ttbCollectGlobals = true;                                              
    dofile( file );                                                          
 end

 function ttAgttemptToWriteReadOnlyTable(t,k,v)                             
    Print( "Attemp to write read only value")                             
 end

 function ttSetErrorOnGlobalCreation()                                      
    _ttbCollectGlobals = false;                                             
 end