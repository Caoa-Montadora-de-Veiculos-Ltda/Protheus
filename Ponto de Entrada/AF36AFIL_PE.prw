#INCLUDE "totvs.ch"
#include "Fileio.ch"

/*/{Protheus.doc} AF36AFIL

 Ponto de entrada AF36AFIL para criar filtros personalizados para selecionar os 
 ativos exibidos na tela de lançamento de ativos em lotes

@author Gilvan
@since 19/08/2025

*/
User Function AF36AFIL()
      
    Local aArea   := GetArea()
    Local cDirIni := GetTempPath()
    Local cTipArq := "Arquivos com separações (*.csv)"//"Todas extensões (*.*) | Arquivos texto (*.txt) | Arquivos com separações (*.csv)"
    Local cTitulo := "Seleção de Arquivo"
    Local lSalvar := .F.
    Local cArqSel := ""
    Local cFil    := "1 = 1"    //000865 - default
    Local cProds  := ""

    IF MsgNoYes("Deseja filtrar os ativos de acordo com um arquivo externo ?","FILTRA")
        
        cArqSel := tFileDialog(;
                               cTipArq,;  
                               cTitulo,;  
                                      ,;         
                               cDirIni,;  
                               lSalvar,;  
                                       ;
                                       )
    
        If ! Empty(cArqSel) .And. File(cArqSel)

            If File(cArqSel)
                Processa({|| cProds := fImporta(cArqSel) }, 'Importando...')
            EndIf
        EndIf

        IF !Empty(cProds)
            cFil := " SN1.N1_CBASE IN "+FormatIn(Substr(cProds,1,Len(cProds)-1),"/")
        Else    // 000865
            MsgAlert("O arquivo não retornou dados.","Verifique")
        Endif

    Endif 
    RestArea(aArea)

Return cFil

/*/{Protheus.doc} fImporta

Processa o arquivo

@author Gilvan
@since 19/08/2025
@Obs: Codigo do ativo devera estar na segunda coluna do arquivo
*/
Static Function fImporta(cArqSel)

    Local cLinAtu    := ""
    Local _cFil      := ""
    Local aLinha     := {}
    Local nLin       := 0
    Local oArquivo
     
    Private cLog     := ""
        
    oArquivo := FWFileReader():New(cArqSel)
      
    If (oArquivo:Open())
  
        If ! (oArquivo:EoF())
            
            oArquivo:Close()
            oArquivo := FWFileReader():New(cArqSel)
            oArquivo:Open()
   
            While (oArquivo:HasLine())

                cLinAtu := oArquivo:GetLine()
                aLinha  := StrTokArr(cLinAtu, ";")

                nLin++

                If nLin > 1
                                 
                    _cFil += aLinha[2]+"/"

                Endif

            EndDo

        Endif
    Endif

Return _cFil
