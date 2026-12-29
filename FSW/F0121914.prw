#include "totvs.ch"

//-------------------------------------------------------------------
// EIC09-ID01219-Claim, Garantia e Reembolso (MIT041) - LSMW -> rastro
//-------------------------------------------------------------------
// Função da LSMW que roda a rotina automática de cada linha (P0100002.prw).
// Fora dela, nada deste fonte roda (nem na tela do EIC09 nem no Repatriamento,
// que também gravam prefixo EIC pela FINA040).
#define F14_LSMW    "U_FPROCCRG"
// Ação 2 = Garantia (índice do F0121911): títulos da LSMW são Garantia.
#define F14_GARANT  2

Static __aExc   := {}   // exclusão em andamento: {nRecSE1, oTit} guardado no FA040B01

//-------------------------------------------------------------------
/*/{Protheus.doc} F0121914
            EIC09-ID01219-Claim, Garantia e Reembolso (MIT041) - LSMW.
            Regra 2 e rastro P55 dos títulos de Garantia carregados pela LSMW
            (CSV -> P60 -> job -> FINA040), chamado pelos PEs do FINA040. A LSMW
            não muda e não grava P56 (P-14).

            Momentos (cMomento), todos só dentro da LSMW (IsInCallStack U_FPROCCRG):
            VALIDA  (FA040INC) -> lógico: prefixo EIC sem chassi e sem referência = .F. (P-15)
            INCLUI  (FA040GRV) -> P55 operação 3, ação IN
            ALTERA  (F040ALT)  -> P55 operação 3, ação AL
            GUARDA  (FA040B01) -> guarda os dados do título que vai ser excluído
            EXCLUI  (FA040DEL) -> P55 operação 3, ação EX (o padrão só chama depois de excluir)

@type       User Function
@author     Joni
@since      20/10/2026
@version    12.1.2510
@param      cMomento, character, momento (ver lista acima)
@return     logical, .T. libera (só VALIDA pode devolver .F.)
@history    20/10/2026; Joni; Criação (GAP EIC09 ID 219 - MIT041 Claim, Garantia e Reembolso).
/*/
//-------------------------------------------------------------------
User Function F0121914(cMomento)
    Local lRet      := .T.
    Local aArea     := {}

    Default cMomento := ""

    If !IsInCallStack(F14_LSMW)
        Return .T.
    EndIf

    aArea           := GetArea()
    cMomento        := Upper(AllTrim(cMomento))

    Do Case
        Case cMomento == "VALIDA"
            lRet    := F14Valida()
        Case cMomento == "INCLUI"
            F14Rastro("IN")
        Case cMomento == "ALTERA"
            F14Rastro("AL")
        Case cMomento == "GUARDA"
            F14Guarda()
        Case cMomento == "EXCLUI"
            F14Exclui()
    EndCase

    RestArea(aArea)

Return lRet

//-------------------------------------------------------------------
/*/{Protheus.doc} F14EhEIC
            O prefixo é o do EIC09 (FS_C012191)?
@type       Static Function
@author     Joni
@since      20/10/2026
@param      cPrefixo, character, prefixo do título
@return     logical
/*/
//-------------------------------------------------------------------
Static Function F14EhEIC(cPrefixo)
    Local cPref     := U_F0121911("PREFIXO")

Return !Empty(cPref) .And. AllTrim(cPrefixo) == cPref

//-------------------------------------------------------------------
/*/{Protheus.doc} F14Valida
            Regra 2 da LSMW: título com prefixo EIC sem chassi e sem referência
            não é gerado; o erro vai para o log da P60. Um dos dois basta (P-15).
            Outro prefixo segue normal (Regra 1).
@type       Static Function
@author     Joni
@since      20/10/2026
@return     logical
/*/
//-------------------------------------------------------------------
Static Function F14Valida()
    Local cChassi   := ""
    Local cRefer    := ""

    If Type("M->E1_PREFIXO") <> "C" .Or. !F14EhEIC(M->E1_PREFIXO)
        Return .T.
    EndIf

    If Type("M->E1_XCHASSI") == "C"
        cChassi     := M->E1_XCHASSI
    EndIf
    If Type("M->E1_XREFER") == "C"
        cRefer      := M->E1_XREFER
    EndIf

    If Empty(cChassi) .And. Empty(cRefer)
        Help(,, "FA040INC",, "Título com prefixo " + AllTrim(M->E1_PREFIXO) + " exige Chassis ou Referência " + ;
            "(E1_XCHASSI ou E1_XREFER).", 1, 0,,,,,, {"Informe o chassi ou a referência da garantia na planilha da LSMW."})
        If Type("lMsErroAuto") == "L"
            lMsErroAuto := .T.
        EndIf
        Return .F.
    EndIf

Return .T.

//-------------------------------------------------------------------
/*/{Protheus.doc} F14Rastro
            Grava o rastro P55 do título da LSMW (SE1 posicionado).
            Falha no rastro não derruba a carga: fica no console.
@type       Static Function
@author     Joni
@since      20/10/2026
@param      cAcaoP55, character, IN ou AL
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F14Rastro(cAcaoP55)
    Local nGrv      := 0
    Local oTit      := Nil

    If !F14EhEIC(SE1->E1_PREFIXO)
        Return Nil
    EndIf

    oTit            := U_F0121911("DADOSTIT", SE1->(RecNo()), 0)
    nGrv            := U_F0121912("GRAVA", cAcaoP55, F14_GARANT, oTit, "LSMW")
    If nGrv < 0
        ConOut("[F0121914] " + DToC(Date()) + " " + Time() + " falha ao gravar o rastro P55 (" + cAcaoP55 + ") do título " + ;
            AllTrim(SE1->E1_PREFIXO) + " " + AllTrim(SE1->E1_NUM) + " " + AllTrim(SE1->E1_PARCELA))
    EndIf
    FreeObj(oTit)

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} F14Guarda
            FA040B01 (antes de excluir, SE1 posicionado): guarda os dados do
            título EIC para o rastro da exclusão.
@type       Static Function
@author     Joni
@since      20/10/2026
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F14Guarda()

    __aExc          := {}
    If F14EhEIC(SE1->E1_PREFIXO)
        __aExc      := {SE1->(RecNo()), U_F0121911("DADOSTIT", SE1->(RecNo()), 0)}
    EndIf

Return Nil

//-------------------------------------------------------------------
/*/{Protheus.doc} F14Exclui
            FA040DEL (depois de excluir; o padrão só chama se deu certo): grava
            o rastro "EX" com os dados guardados no FA040B01 do mesmo título.
@type       Static Function
@author     Joni
@since      20/10/2026
@return     nil
/*/
//-------------------------------------------------------------------
Static Function F14Exclui()
    Local nGrv      := 0

    If Len(__aExc) == 2 .And. __aExc[1] == SE1->(RecNo())
        nGrv        := U_F0121912("GRAVA", "EX", F14_GARANT, __aExc[2], "LSMW")
        If nGrv < 0
            ConOut("[F0121914] " + DToC(Date()) + " " + Time() + " falha ao gravar o rastro P55 (EX) do título RecNo " + ;
                cValToChar(__aExc[1]))
        EndIf
        FreeObj(__aExc[2])
    EndIf
    __aExc          := {}

Return Nil
