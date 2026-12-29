#include "Protheus.ch"
#Include "Totvs.ch"
#Include "FWMVCDef.ch"
#Include "TOPCONN.CH"

/*/{Protheus.doc} F0141301
    Exclusão em massa de título do borderô
    @type  Function
    @author user
    Edson Bella
    @since 05/01/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/

User Function F0141301()

Local aArea     := GetArea()
Local aCampos   := {}
Local oTempTable:= Nil
Local aColunas  := {}
Local cFontPad  := 'Tahoma'
Local oFontGrid := TFont():New(cFontPad,,-14)
Local aParamBox := {}
Local aRet      := {}

//Janela e componentes
Private oDlgMark
Private oPanGrid
Private oMarkBrowse
Private cAliasTmp := GetNextAlias()
Private aRotina   := MenuDef()
Private _ENTER    := CHR(13)+CHR(10)
Private cNumbor   := ""

//Tamanho da janela
Private aTamanho := MsAdvSize()
Private nJanLarg := aTamanho[5]
Private nJanAltu := aTamanho[6]

AAdd(aParamBox, {1, "Borderô "    	, Space(06)        ,"999999",,,, 050	, .F.	})

If ParamBox(aParamBox,"Parâmetros...",@aRet)

    cNumbor := MV_PAR01

    //Adiciona as colunas que serão criadas na temporária
    //        (cAliasTmp)->OK := Space(2)
    aAdd(aCampos, { 'OK'        , 'C', 2 , 0}) //Flag para marcação
    aAdd(aCampos, {"E1_FILORIG" , 'C', GetSx3Cache("E1_FILORIG" ,"X3_TAMANHO"), 0})
    aAdd(aCampos, {"E1_FILIAL"  , 'C', GetSx3Cache("E1_FILIAL"  ,"X3_TAMANHO"), 0})
    aAdd(aCampos, {"E1_PREFIXO" , 'C', GetSx3Cache("E1_PREFIXO" ,"X3_TAMANHO"), 0})
    aAdd(aCampos, {"E1_NUM"     , 'C', GetSx3Cache("E1_NUM"     ,"X3_TAMANHO"), 0})
    aAdd(aCampos, {"E1_TIPO"    , 'C', GetSx3Cache("E1_TIPO"    ,"X3_TAMANHO"), 0})
    aAdd(aCampos, {"E1_PARCELA" , 'C', GetSx3Cache("E1_PARCELA" ,"X3_TAMANHO"), 0})
    aAdd(aCampos, {"E1_CLIENTE" , 'C', GetSx3Cache("E1_CLIENTE" ,"X3_TAMANHO"), 0})
    aAdd(aCampos, {"E1_LOJA"    , 'C', GetSx3Cache("E1_LOJA"    ,"X3_TAMANHO"), 0})
    aAdd(aCampos, {"E1_EMISSAO" , 'D', GetSx3Cache("E1_EMISSAO" ,"X3_TAMANHO"), 0})
    aAdd(aCampos, {"E1_VALOR"   , 'N', GetSx3Cache("E1_VALOR"   ,"X3_TAMANHO"), 0})
    aAdd(aCampos, {"RECSE1"     , 'N', 10                                     , 0})

    //Cria a tabela temporária
    oTempTable:= FWTemporaryTable():New(cAliasTmp)
    oTempTable:SetFields(aCampos)
    oTempTable:Create()

    //Popula a tabela temporária
    Processa({|| F01413011()}, 'Processando...')

    //Adiciona as colunas que serão exibidas no FWMarkBrowse
    aColunas := F01413012()

    //Criando a janela
    DEFINE MSDIALOG oDlgMark TITLE 'Exclusão de títulos do borderô em massa' FROM 000, 000  TO nJanAltu, nJanLarg COLORS 0, 16777215 PIXEL

    //Dados
    oPanGrid := tPanel():New(001, 001, '', oDlgMark, , , , RGB(000,000,000), RGB(254,254,254), (nJanLarg/2)-1,     (nJanAltu/2 - 1))
    oMarkBrowse := FWMarkBrowse():New()
    oMarkBrowse:SetAlias(cAliasTmp)
    oMarkBrowse:SetDescription('Exclusão em massa')
    oMarkBrowse:DisableFilter()
    oMarkBrowse:DisableConfig()
    oMarkBrowse:DisableSeek()
    oMarkBrowse:DisableSaveConfig()
    oMarkBrowse:SetFontBrowse(oFontGrid)
    oMarkBrowse:SetFieldMark('OK')
    oMarkBrowse:SetTemporary(.T.)
    oMarkBrowse:SetColumns(aColunas)

    //oMarkBrowse:AllMark()
    oMarkBrowse:SetOwner(oPanGrid)
    oMarkBrowse:Activate()
    ACTIVATE MsDialog oDlgMark CENTERED

    //Deleta a temporária e desativa a tela de marcação
    oTempTable:Delete()
    oMarkBrowse:DeActivate()
End

RestArea(aArea)

Return

/*/{Protheus.doc} F01413011
    Exclusão do título no borderô - Busca borderô e carrega tab temporária
    @type  Static Function
    @author user
    Edson Bella
    @since 05/01/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
Static Function F01413011()

Local cQuery    := ""
Local cAlSE1    := GetNextAlias()

cQuery := "SELECT E1_FILORIG, E1_FILIAL, E1_PREFIXO, E1_NUM, E1_TIPO, E1_PARCELA, E1_CLIENTE, E1_LOJA, E1_EMISSAO, E1_VALOR, SE1.R_E_C_N_O_ E1RECNO " + _ENTER
cQuery += "FROM " + RetSqlName("SE1") + " SE1 " + _ENTER
cQuery += " WHERE SE1.D_E_L_E_T_ = ' ' "                                + _ENTER
cQuery += "   AND E1_FILIAL      = '" + xFilial("SE1")         + "' "   + _ENTER
cQuery += "   AND E1_SALDO       > 0 "                                  + _ENTER  // Somente títulos em aberto
cQuery += "   AND E1_NUMBOR      = '" + cNumbor + "' " + _ENTER  // Somente o bordero

dbUseArea(.T.,"TOPCONN",TcGenQry(,,cQuery),cAlSE1,.T.,.F.)

dbGoTop()

While (cAlSE1)->(!EoF())

   RecLock(cAliasTmp, .T.)
   //        (cAliasTmp)->OK := Space(2)
   (cAliasTmp)->E1_FILORIG     := (cAlSE1)->E1_FILORIG
   (cAliasTmp)->E1_FILIAL      := (cAlSE1)->E1_FILIAL
   (cAliasTmp)->E1_PREFIXO     := (cAlSE1)->E1_PREFIXO
   (cAliasTmp)->E1_NUM         := (cAlSE1)->E1_NUM
   (cAliasTmp)->E1_TIPO        := (cAlSE1)->E1_TIPO
   (cAliasTmp)->E1_PARCELA     := (cAlSE1)->E1_PARCELA
   (cAliasTmp)->E1_CLIENTE     := (cAlSE1)->E1_CLIENTE
   (cAliasTmp)->E1_LOJA        := (cAlSE1)->E1_LOJA
   (cAliasTmp)->E1_EMISSAO     := StoD((cAlSE1)->E1_EMISSAO)
   (cAliasTmp)->E1_VALOR       := (cAlSE1)->E1_VALOR
   (cAliasTmp)->RECSE1         := (cAlSE1)->E1RECNO
   (cAliasTmp)->(MsUnlock())
   
   (cAlSE1)->(DbSkip())

EndDo

(cAlSE1)->(DbCloseArea())

Return

/*/{Protheus.doc} F01413012
Função que gera as colunas usadas no browse (similar ao antigo aHeader)
@author Luciano Garcia
@since 29/01/2025
@version 1.0
@type function
/*/
Static Function F01413012()

Local nAtual   := 0
Local aColunas := {}
Local aEstrut  := {}
Local oColumn

//Adicionando campos que serão mostrados na tela
//[1] - Campo da Temporaria
//[2] - Titulo
//[3] - Tipo
//[4] - Tamanho
//[5] - Decimais
//[6] - Máscara
aAdd(aEstrut, {"E1_FILIAL"  , "Filial"      , 'C', GetSx3Cache("E1_FILIAL"  ,"X3_TAMANHO"),, GetSx3Cache("E1_FILIAL"    ,"X3_PICTURE") , ''})
aAdd(aEstrut, {"E1_PREFIXO" , "Prefixo"     , 'C', GetSx3Cache("E1_PREFIXO" ,"X3_TAMANHO"),, GetSx3Cache("E1_PREFIXO"   ,"X3_PICTURE") , ''})
aAdd(aEstrut, {"E1_NUM"     , "Número"      , 'C', GetSx3Cache("E1_NUM"     ,"X3_TAMANHO"),, GetSx3Cache("E1_NUM"       ,"X3_PICTURE") , ''})
aAdd(aEstrut, {"E1_TIPO"    , "Tipo"        , 'C', GetSx3Cache("E1_TIPO"    ,"X3_TAMANHO"),, GetSx3Cache("E1_TIPO"      ,"X3_PICTURE") , ''})
aAdd(aEstrut, {"E1_PARCELA" , "Parcela"     , 'C', GetSx3Cache("E1_PARCELA" ,"X3_TAMANHO"),, GetSx3Cache("E1_PARCELA"   ,"X3_PICTURE") , ''})
aAdd(aEstrut, {"E1_CLIENTE" , "Cliente"     , 'C', GetSx3Cache("E1_CLIENTE" ,"X3_TAMANHO"),, GetSx3Cache("E1_CLIENTE"   ,"X3_PICTURE") , ''})
aAdd(aEstrut, {"E1_LOJA"    , "Loja"        , 'C', GetSx3Cache("E1_LOJA"    ,"X3_TAMANHO"),, GetSx3Cache("E1_LOJA"      ,"X3_PICTURE") , ''})
aAdd(aEstrut, {"E1_EMISSAO" , "Emissão"     , 'D', GetSx3Cache("E1_EMISSAO" ,"X3_TAMANHO"),, GetSx3Cache("E1_EMISSASO"  ,"X3_PICTURE") , ''})
aAdd(aEstrut, {"E1_VALOR"   , "Valor"       , 'N', GetSx3Cache("E1_VALOR"   ,"X3_TAMANHO"),, GetSx3Cache("E1_VALOR"     ,"X3_PICTURE") , ''})

//Percorrendo todos os campos da estrutura
For nAtual := 1 To Len(aEstrut)
    //Cria a coluna
    oColumn := FWBrwColumn():New()
    oColumn:SetData(&('{|| ' + cAliasTmp + '->' + aEstrut[nAtual][1] +'}'))
    oColumn:SetTitle(aEstrut[nAtual][2])
    oColumn:SetType(aEstrut[nAtual][3])
    oColumn:SetSize(aEstrut[nAtual][4])
    oColumn:SetDecimal(aEstrut[nAtual][5])
    oColumn:SetPicture(aEstrut[nAtual][6])
    //Adiciona a coluna
    aAdd(aColunas, oColumn)
Next

Return aColunas

/*/{Protheus.doc} F01413013
    Exclusão do título no borderô
    @type  Static Function
    @author user
    Edson Bella
    @since 05/01/2026
    @version version
    @param param_name, param_type, param_descr
    @return return_var, return_type, return_description
    @example
    (examples)
    @see (links_or_references)
/*/
User Function F0141302()

Local lRet      := .T.
Local cMarca    := oMarkBrowse:Mark()

Private nRadio := 1

pergunte("FIN590",.F.)

dbSelectArea(cAliasTmp)
DbGoTop()

Whil !eof()

    If oMarkBrowse:IsMark(cMarca)
        DBSelectArea("SE1")
        dbGoTo((cAliasTmp)->RECSE1)
        lRet := FA590Canc(,,,.T.)

        dbSelectArea(cAliasTmp)
        RecLock(cAliasTmp)
        DbDelete()
        MsUnLock()
    End

    dbSkip()

End

Return lRet

/*/{Protheus.doc} MenuDef
Botões usados no Browse
@author Edson Bella
@since 05/01/26
@version 1.0
@type function
/*/
Static Function MenuDef()

Local aRotina := {}

//Criação das opções
Add Option aRotina Title 'Exclui tít.'     Action 'U_F0141302()'          Operation 2 Access 0

Return aRotina
