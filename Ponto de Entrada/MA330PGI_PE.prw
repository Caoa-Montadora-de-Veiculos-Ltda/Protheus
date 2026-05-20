#include "protheus.ch"
#Include "TOTVS.ch"

/*/{Protheus.doc} MA330PGI
https://tdn.totvs.com/pages/releaseview.action?pageId=73893614
@type function
@version  
@author dione
@since 06/05/2026
@return variant, return_description
/*/

User Function MA330PGI()
    
    Local aAreaSX6 := SX6->(FWGetArea())
    Local _nNumLin := GetMV("MV_NUMLIN")
    Local _nNumMan := GetMV("MV_NUMMAN")
//    Local _cControl := SuperGetMV("CMV_EST009", .F., 0)

    //Faço o backup do MV_NUMLIN no CMV_EST007
    PUTMV("CMV_EST007", _nNumLin)
    If _nNumLin <> 900
        PUTMV("MV_NUMLIN",'900')
    Endif

    //Faço o backup do MV_NUMMAN no CMV_EST008
    PUTMV("CMV_EST008", _nNumMan)
    If _nNumMan <> 900
        PUTMV("MV_NUMMAN",'900')
    Endif

    FWRestArea(aAreaSX6)

Return 
