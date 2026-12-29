#Include "Protheus.ch"
#include "rwmake.ch"
#include "tbiconn.ch"

/*/FA330CMP
O ponto de entrada FA330CMP é utilizado após a confirmação dos títulos selecionados.
Author : Alan Oliveira  
Since  : 27/11/2025 
Link   : https://tdn.totvs.com/pages/releaseview.action?pageId=640904540
/*/
User Function FA330CMP()

    Local aArea     := FwGetArea()
    Local aAreaSE1  := SE1->(FwGetArea())
    Local cXEmp     := ""//Padr(xFilial("SE1"),GetSx3Cache("E1_XEMP","X3_TAMANHO"))
    Local cDivs     := ""//SUBSTR(SM0->M0_CGC,11,4)
    Local cXfil     := ""//SubStr(cFilAnt,7,4)
    Local cChaveSE1 := "CR"+cPrefixo+cNum+cParcela+"NCC"
    Local cNatureza := "" // Natureza padrão para NCC
    Local cFilialOri:= xFilial("SE1")
    Local cTipoDoc  := "NCC"
    Local aVetor    := {}
    Local cNumtit   := ""
    Local nRecSE1Ori:= "" // Código de razão do título compensado
    Local nRecOri   := SE1->(RECNO())
    Local cForma    := ""
    Local cXtpSap   := ""
    Local cXchassi  := ""
    Local cXrefer   := ""
    Local cXnumatr  := ""
    Local cTPSAP    := ""

    Private lMsHelpAuto := .F.							
    Private lMsErroAuto := .F.

    nRecSE1Ori:= VerCodRaz(cFilialOri,cPrefixo, cNum, cParcela,cCliente, cLoja,cTipoOr)

    If nRecSE1Ori > 0
        SE1->(DbGoTo(nRecSE1Ori))

        If SE1->E1_XCODRAZ <> 'F' 
            Return
        Endif 

        cNatureza := SE1->E1_NATUREZ
        cXEmp     := SE1->E1_XEMP
        cDivs     := SE1->E1_XDIVIS
        cXfil     := SE1->E1_XFIL
        cForma    := SE1->E1_XFORMA
        cXtpSap   := SE1->E1_XTPSAP
        cXchassi  := SE1->E1_XCHASSI
        cXrefer   := SE1->E1_XREFER
        cXnumatr  := SE1->E1_XNUMATR
        cTPSAP    := SE1->E1_XTPSAP 

    Else
        Return
    Endif


    //Retorna o registro ao padrão.
    If nRecSE1Ori > 0
        SE1->(DbGoTo(nRecOri))
    Endif

    cNumtit := VerTitNCC(cFilialOri,cPrefixo, cNum, cParcela,cCliente, cLoja)

    aVetor := { {"E1_PREFIXO" , cPrefixo        , Nil},;
                {"E1_NUM"     , cNumtit        , Nil},;
                {"E1_PARCELA" , cParcela        , Nil},;
                {"E1_TIPO"    , cTipoDoc       , Nil},;
                {"E1_FILIAL"  , cFilialOri        , Nil},;
                {"E1_CLIENTE" , cCliente        , Nil},;
                {"E1_LOJA"    , cLoja           , Nil},;
                {"E1_EMISSAO" , dDatabase       , Nil},;
                {"E1_VENCTO"  , dDatabase       , Nil},;
                {"E1_XEMP"    , cXEmp           , Nil},;
                {"E1_XDIVIS"  , cDivs           , Nil},;
                {"E1_XFIL"    , cXfil           , Nil},;          
                {"E1_VALOR"   , nValor          , Nil},; 
                {"E1_TITPAI"  , cChaveSE1       , Nil},;
                {"E1_NATUREZ" , cNatureza       , Nil},;
                {"E1_XNUMATR"  ,cXnumatr        , Nil},;
                {"E1_XREFER"   ,cXrefer         , Nil},;
                {"E1_XFORMA "  ,cForma          , Nil},;
                {"E1_XTPSAP"  , cTPSAP          , Nil},;
                {"E1_XCHASSI" , cXchassi        , Nil},;
                {"E1_XCODRAZ" , "A"             , Nil}}

    MSExecAuto({|x, y| FINA040(x, y)}, aVetor, 3)

    If lMsErroAuto 
        If !isblind()   
            FWAlertError("Erro ao incluir NCC", "PE.FA330CMP")
            MostraErro()
        Endif
    Else
        If !isblind()   
            FWAlertSuccess("NCC gerada com sucesso.", "PE.FA330CMP")
        Endif
    Endif

    SE1->(FWRestArea(aAreaSE1))
    FWRestArea(aArea)

Return

/*
Verifica se existe uma NCC com os mesmos dados do Título Compensado.
*/
Static Function VerTitNCC(cFilialOri,cPrefixo, cNum, cParcela,cCliente, cLoja)

    Local cQuery := ""
    Local cNumTit:= ""
    Local cRet  := ""

    //Contador de Registros
    cQuery  := "SELECT NVL(SE1.E1_NUM,'') NUMERO FROM "+RetSqlName("SE1") + " SE1 WHERE SE1.E1_FILIAL = '"+cFilial+"' AND SE1.E1_PREFIXO = '"+cPrefixo+"' "
    cQuery  += "AND SE1.E1_NUM = '"+cNum+"' AND SE1.E1_PARCELA = '"+cParcela+"' AND SE1.E1_CLIENTE = '"+cCliente+"' AND SE1.E1_LOJA = '"+cLoja+"' AND SE1.E1_TIPO = 'NCC' "
    cQuery  += "AND D_E_L_E_T_ = ' ' "   
    cNumTit    := MPSysExecScalar(cQuery,"NUMERO")

    If Empty(cNumTit)
        cRet := cNum
    Else
        //Não existe NCC, gerar um novo número
        cNumTit := GetSxeNum("SE1","E1_NUM")
        ConfirmSx8()
        cRet := cNumTit
    endif

Return cRet

/*
Verifica se CODRAZ do título é to tipo F.
*/
Static Function VerCodRaz(cFilialOri,cPrefixo, cNum, cParcela,cCliente, cLoja,cTipoOr)
    
    Local cQuery   := ""
    Local _nTipoRaz := ""

    //Contador de Registros
    cQuery  := "SELECT NVL(SE1.R_E_C_N_O_,'') RECSE1 FROM "+RetSqlName("SE1") + " SE1 WHERE SE1.E1_FILIAL = '"+cFilial+"' AND SE1.E1_PREFIXO = '"+cPrefixo+"' "
    cQuery  += "AND SE1.E1_NUM = '"+cNum+"' AND SE1.E1_PARCELA = '"+cParcela+"' AND SE1.E1_CLIENTE = '"+cCliente+"' AND SE1.E1_LOJA = '"+cLoja+"' AND SE1.E1_TIPO = '"+cTipoOr+"' "
    cQuery  += "AND D_E_L_E_T_ = ' ' AND SE1.E1_XCODRAZ = 'F' "   
    _nTipoRaz:= MPSysExecScalar(cQuery,"RECSE1")

Return _nTipoRaz
