#include "protheus.ch"
#Include "TOTVS.ch"

/*/{Protheus.doc} MA330PGF
https://tdn.totvs.com/pages/releaseview.action?pageId=73082852
@type function
@version  
@author dione
@since 06/05/2026
@return variant, return_description
/*/

User Function MA330PGF()
    
    Local aAreaSX6 := SX6->(FWGetArea())
    Local _nNumLin := GetMV("MV_NUMLIN")
    Local _nNumMan := GetMV("MV_NUMMAN")
    Local _nLinBkp := GetMV("CMV_EST007")
    Local _nManBkp := GetMV("CMV_EST008")

    //Se o MV_NUMLIN foi alterado no PE MA330PGI, volto o backup
    If _nNumLin = 900
        PUTMV("MV_NUMLIN", _nLinBkp)
    Endif

    //Se o MV_NUMMAN foi alterado no PE MA330PGI, volto o backup
    If _nNumMan = 900
        PUTMV("MV_NUMMAN", _nManBkp)
    Endif

    FWRestArea(aAreaSX6)

Return 
