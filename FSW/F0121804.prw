#INCLUDE "TOTVS.CH"
/*/{Protheus.doc} F0121804
            Bloqueio para alteracao/baixa para Titulos de origem do EIC
            GAP ID 218

            Tabela P56

@author     Gisele Morais   
@since      22/10/2026          
@version    12.1.2410
@type       User function

@see  FA040ALT
@history 31/10/2026; Joni; EIC09 (ID 219): libera o motor do Controle Fin Import (lEIC09Mot).
/*/
User Function F0121804()
    Local lRet      := .T.

    If ( LEFT(SE1->E1_ORIGEM,6) $ "F01218,F01219" .and. !FwIsInCallStack("U_F0121801") .and. !( Type("lEIC09Mot") == "L" .and. lEIC09Mot ) )

        lRet := .F.
        HELP(" ",1,"FAORIEIC")
    EndIf
    
Return lRet
